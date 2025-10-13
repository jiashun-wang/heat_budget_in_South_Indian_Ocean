#!/usr/bin/env python3
import os
import glob
import xarray as xr
import numpy as np

def get_input(prompt, default):
    """命令行交互，按回车使用默认值"""
    val = input(f"{prompt} (默认: {default}): ").strip()
    return val if val else default

def crop_nc_file(input_file, lon_min, lon_max, lat_min, lat_max, output_dir):
    """读取nc文件并进行空间裁剪，保存到输出目录"""
    print(f"处理文件: {input_file}")
    ds = xr.open_dataset(input_file, engine='netcdf4')

    if 'lon' in ds.coords and 'lat' in ds.coords:
        ds_crop = ds.sel(lon=slice(lon_min, lon_max),
                         lat=slice(lat_min, lat_max))
    elif 'longitude' in ds.coords and 'latitude' in ds.coords:
        ds_crop = ds.sel(longitude=slice(lon_min, lon_max),
                         latitude=slice(lat_min, lat_max))
    elif 'nav_lon' in ds and 'nav_lat' in ds:
        lon2d = ds['nav_lon']
        lat2d = ds['nav_lat']
        mask = ((lon2d >= lon_min) & (lon2d <= lon_max) &
                (lat2d >= lat_min) & (lat2d <= lat_max))
        yy, xx = np.where(mask)
        y_min, y_max = yy.min(), yy.max()
        x_min, x_max = xx.min(), xx.max()
        ds_crop = ds.isel(y=slice(y_min, y_max+1),
                          x=slice(x_min, x_max+1))
    else:
        print(f"[警告] 文件 {input_file} 无法识别经纬度坐标，跳过。")
        return

    filename = os.path.basename(input_file)
    output_file = os.path.join(output_dir, filename)
    ds_crop.to_netcdf(output_file)
    print(f"已保存裁剪结果到: {output_file}")

def estimate_combined_size(file_list):
    """估算合并后的总文件大小（字节 -> MB/GB）"""
    total_bytes = 0
    for f in file_list:
        total_bytes += os.path.getsize(f)
    total_mb = total_bytes / (1024*1024)
    if total_mb > 1024:
        return f"{total_mb/1024:.2f} GB"
    else:
        return f"{total_mb:.2f} MB"

def combine_files(file_list, output_file):
    """合并所有 nc 文件为一个总文件"""
    print(f"开始合并 {len(file_list)} 个文件到 {output_file}...")
    ds_combined = xr.open_mfdataset(file_list, combine='by_coords')
    ds_combined.to_netcdf(output_file)
    print(f"合并完成，已生成: {output_file}")

def split_by_year(file_list, output_dir, base_name):
    """按年份生成文件"""
    print("开始逐年生成文件...")
    ds_all = xr.open_mfdataset(file_list, combine='by_coords')
    years = np.unique(ds_all['time_counter'].dt.year.values)
    for y in years:
        ds_year = ds_all.sel(time_counter=str(y))  # 按年份选择数据
        out_file = os.path.join(output_dir, f"{base_name}_{y}.nc")
        ds_year.to_netcdf(out_file)
        print(f"已生成: {out_file}")

def main():
    print("=== ORAS5 NetCDF 批量空间裁剪 ===")

    default_input_dir = "data/ORAS5/SST"
    default_output_dir = "data/ORAS5/Indonesian-Seas"
    default_lon_min = 20
    default_lon_max = 140
    default_lat_min = -60
    default_lat_max = 0

    input_dir = get_input("输入NC文件所在目录", default_input_dir)
    output_dir = get_input("输出目录", default_output_dir)
    lon_min = float(get_input("经度最小值", default_lon_min))
    lon_max = float(get_input("经度最大值", default_lon_max))
    lat_min = float(get_input("纬度最小值", default_lat_min))
    lat_max = float(get_input("纬度最大值", default_lat_max))

    os.makedirs(output_dir, exist_ok=True)
    nc_files = glob.glob(os.path.join(input_dir, "*.nc"))
    if not nc_files:
        print("未找到任何nc文件，请检查路径。")
        return

    print(f"找到 {len(nc_files)} 个nc文件，开始裁剪...")
    for nc_file in nc_files:
        crop_nc_file(nc_file, lon_min, lon_max, lat_min, lat_max, output_dir)

    print("=== 全部文件裁剪完成 ===")

    # 裁剪后的文件列表
    cropped_files = glob.glob(os.path.join(output_dir, "*.nc"))
    est_size = estimate_combined_size(cropped_files)
    print(f"[信息] 如果合并成一个总文件，预计大小: {est_size}")

    # 选择模式
    print("请选择合并模式：")
    print("1: 生成一个总文件")
    print("2: 按年份生成文件")
    print("3: 维持原文件结构（不合并）")
    mode = get_input("输入选项号", "3")

    if mode == "1":
        total_file_name = get_input("设置总文件名", "ORAS5_Indonesian_Seas.nc")
        total_file_path = os.path.join(output_dir, total_file_name)
        combine_files(cropped_files, total_file_path)

    elif mode == "2":
        base_name = get_input("设置逐年文件基础名", "ORAS5_Indonesian_Seas")
        split_by_year(cropped_files, output_dir, base_name)

    else:
        print("[提示] 保留原裁剪文件，不做合并。")

    print("=== 操作完成 ===")

if __name__ == "__main__":
    main()
