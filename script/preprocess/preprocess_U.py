import os
import warnings
import xarray as xr
import numpy as np
from tqdm import tqdm

# ==== 环境设置 ====
xr.set_options(use_new_combine_kwarg_defaults=True)
warnings.filterwarnings("ignore", category=UserWarning, module="dask._task_spec")

input_dir = "data/raw/ORAS5/zonal_velocity"
output_path = "data/intermediate/ORAS5_zonal_velocity_filtered.nc"

# 筛选条件
lon_min, lon_max = 20, 140
lat_min, lat_max = -60, 0
depth_limit = 26

# ==== 文件列表 ====
nc_files = sorted([
    os.path.join(input_dir, f)
    for f in os.listdir(input_dir)
    if f.endswith(".nc")
])

if len(nc_files) == 0:
    raise FileNotFoundError(f"❌ 没有在 {input_dir} 找到 .nc 文件")

print(f"找到 {len(nc_files)} 个文件，将逐个筛选并保存...")

# ==== 初始化标志 ====
first = True

# ==== 逐文件处理 ====
for file in tqdm(nc_files, desc="处理进度"):
    # 懒加载文件
    ds = xr.open_dataset(file)

    # 加载坐标到内存（单文件的坐标不大）
    if "time_counter" in ds["nav_lat"].dims:
        lat = ds["nav_lat"].isel(time_counter=0).values
        lon = ds["nav_lon"].isel(time_counter=0).values
    else:
        lat = ds["nav_lat"].values
        lon = ds["nav_lon"].values

    # 直接在 numpy 中构建掩码
    mask_values = ((lat >= lat_min) & (lat <= lat_max) &
                   (lon >= lon_min) & (lon <= lon_max))

    # 获取索引
    y_idx, x_idx = np.where(mask_values)

    # 切片数据（深度限制 + 空间限制）
    ds = ds.isel(depthu=slice(0, depth_limit), y=y_idx, x=x_idx)

    # 构建一维坐标
    lat_sel = lat[mask_values]
    lon_sel = lon[mask_values]

    voz = ds['vozocrtx'].stack(point=("y", "x"))
    voz = voz.assign_coords(lat=("point", lat_sel), lon=("point", lon_sel))
    voz = voz.drop_vars(["y", "x"], errors="ignore")

    # 新的 Dataset
    ds_new = xr.Dataset(
        {"vozocrtx": voz},
        coords={
            "time_counter": ds["time_counter"],
            "depthu": ds["depthu"],
            "lat": ("point", lat_sel),
            "lon": ("point", lon_sel),
        },
    )

    enc = {'vozocrtx': {'zlib': True, 'complevel': 4}}

    # 写入文件（第一次创建，后续追加）
    if first:
        ds_new.to_netcdf(output_path, mode="w", encoding=enc)
        first = False
    else:
        ds_new.to_netcdf(output_path, mode="a", encoding=enc)

print(f"\n✅ 全部文件处理完成！输出位于：{output_path}")

# 最终数据检查
final_ds = xr.open_dataset(output_path)
print("\n最终数据结构：")
print(final_ds)
