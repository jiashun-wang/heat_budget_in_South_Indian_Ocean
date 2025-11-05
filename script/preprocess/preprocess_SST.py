import xarray as xr
import numpy as np
import glob
import os
import psutil
from tqdm import tqdm
from scipy.interpolate import griddata
from joblib import Parallel, delayed
import multiprocessing as mp

def get_auto_parallel_params(sst_cropped, lon_grid, lat_grid):
    """根据 CPU 和内存自动估算并行参数"""
    total_cores = os.cpu_count() or 4
    perf_cores = max(1, total_cores // 2)
    avail_mem = psutil.virtual_memory().available

    frame_size_bytes = lon_grid.size * lat_grid.size * 8
    src_frame_size = sst_cropped.isel(time_counter=0).values.nbytes
    frame_total_size = frame_size_bytes + src_frame_size
    max_frames = int((avail_mem * 0.8) / frame_total_size)

    chunk_size = max(5, min(max_frames, 20))
    n_jobs = min(perf_cores, max(1, total_cores - 2))

    print(f"[自动调整] 可用内存: {avail_mem/1024**3:.2f} GB")
    print(f"[自动调整] 总核数: {total_cores}, 性能核: {perf_cores}")
    print(f"[自动调整] 每帧数据大小: {frame_total_size/1024**2:.2f} MB")
    print(f"[自动调整] 推荐 chunk_size: {chunk_size}, 推荐并行核心数: {n_jobs}")
    return chunk_size, n_jobs

def interp_time_slice(ti, lon_cropped, lat_cropped, sst_cropped, lon_grid, lat_grid, method):
    """
    插值一个时间片，确保 points 与 values 数量一致，并过滤 NaN
    """
    sst_slice = sst_cropped.isel(time_counter=ti).values
    lon_flat = lon_cropped.ravel()
    lat_flat = lat_cropped.ravel()
    val_flat = sst_slice.ravel()

    # 安全长度一致处理
    min_len = min(len(lon_flat), len(lat_flat), len(val_flat))
    lon_flat = lon_flat[:min_len]
    lat_flat = lat_flat[:min_len]
    val_flat = val_flat[:min_len]

    points = np.column_stack((lon_flat, lat_flat))

    # 过滤 NaN
    mask_valid = ~np.isnan(val_flat)
    points = points[mask_valid]
    values = val_flat[mask_valid]

    return griddata(points, values, (lon_grid, lat_grid), method=method)

def resample_sst_irregular_auto(data_dir, output_file,
                                lon_min, lon_max, lat_min, lat_max,
                                step, method="linear"):
    """
    自动调节并行参数的重采样版本（安全版）
    """
    nc_files = sorted(glob.glob(os.path.join(data_dir, "*.nc")))
    if not nc_files:
        raise FileNotFoundError("未找到 nc 文件，请检查路径")

    # 取消 parallel=True 避免多进程冲突
    with xr.set_options(use_new_combine_kwarg_defaults=True):
        ds = xr.open_mfdataset(nc_files, combine='by_coords')

    lon, lat, sst = ds['nav_lon'], ds['nav_lat'], ds['sosstsst']

    # === 调整经度 ===
    split_index = 430
    x_size = lon.sizes['x']
    new_x_order = np.r_[np.arange(split_index, x_size), np.arange(0, split_index)]
    lon_reordered = lon.isel(x=new_x_order)
    lat_reordered = lat.isel(x=new_x_order)
    sst_reordered = sst.isel(x=new_x_order)

    # === 裁剪范围 ===
    mask = (lon_reordered >= lon_min) & (lon_reordered <= lon_max) & \
           (lat_reordered >= lat_min) & (lat_reordered <= lat_max)
    y_indices = np.unique(np.where(mask)[0])
    x_indices = np.unique(np.where(mask)[1])

    lon_cropped = lon_reordered.isel(y=y_indices, x=x_indices).values
    lat_cropped = lat_reordered.isel(y=y_indices, x=x_indices).values
    sst_cropped = sst_reordered.isel(y=y_indices, x=x_indices)

    # === 安全检查 ===
    assert lon_cropped.shape == lat_cropped.shape, \
        f"经纬度裁剪后形状不一致: {lon_cropped.shape} vs {lat_cropped.shape}"
    assert sst_cropped.shape[1:] == lon_cropped.shape, \
        f"SST裁剪空间形状与经纬度不一致: {sst_cropped.shape[1:]} vs {lon_cropped.shape}"

    # === 创建规则网格 ===
    lon_target = np.arange(lon_min, lon_max + step, step)
    lat_target = np.arange(lat_min, lat_max + step, step)
    lon_grid, lat_grid = np.meshgrid(lon_target, lat_target)

    time_vals = sst_cropped["time_counter"].values
    total_time = sst_cropped.sizes['time_counter']

    # === 自动计算并行参数 ===
    chunk_size, n_jobs = get_auto_parallel_params(sst_cropped, lon_grid, lat_grid)

    # === 分批并行插值 ===
    print(f"总时间片: {total_time}, 每批: {chunk_size} 帧, 并行核心: {n_jobs}")
    sst_interp_all = []
    for start in tqdm(range(0, total_time, chunk_size), desc="批次进度"):
        end = min(start + chunk_size, total_time)
        batch_results = Parallel(n_jobs=n_jobs, backend="loky")(
            delayed(interp_time_slice)(
                ti, lon_cropped, lat_cropped, sst_cropped, lon_grid, lat_grid, method
            )
            for ti in range(start, end)
        )
        sst_interp_all.extend(batch_results)

    sst_interp_all = np.array(sst_interp_all)

    # === 保存结果 ===
    ds_out = xr.Dataset(
        {"sst": (("time", "lat", "lon"), sst_interp_all)},
        coords={"time": time_vals, "lon": lon_target, "lat": lat_target}
    )
    os.makedirs(os.path.dirname(output_file), exist_ok=True)
    ds_out.to_netcdf(output_file, format="NETCDF4")
    print(f"完成并行重采样，保存到: {output_file}")

    return ds_out

def main():
    data_dir = "/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/sea_surface_temperature"
    output_file = "/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5_SST_crop_interp_irregular_para.nc"

    resample_sst_irregular_auto(
        data_dir=data_dir,
        output_file=output_file,
        lon_min=20,
        lon_max=140,
        lat_min=-60,
        lat_max=0,
        step=0.25,
        method="linear"
    )

if __name__ == "__main__":
    # macOS 多进程用 fork 保证与 Jupyter 行为一致
    mp.set_start_method("fork")
    main()
