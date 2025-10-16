#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
ORAS5 SST 全球裁剪（格林尼治到格林尼治线版本，macOS）
✅ 经度调整为 -180° ~ 180°（以格林尼治为中心）
✅ 自动处理 0–360° 数据为 -180–180° 表示
"""

import xarray as xr
import numpy as np
import glob
import os
from tqdm import tqdm

# === 裁剪范围参数 ===
lon_min, lon_max = -180, 180
lat_min, lat_max = -90, 90

# === 数据路径与输出路径 ===
data_dir = "data/ORAS5/SST/"
output_file = "data/global/ORAS5_global_SST_lon-180_180.nc"


def normalize_longitude(lon_da):
    """将经度标准化为 -180° ~ 180°"""
    lon = lon_da.copy()
    # 先统一为 0–360
    lon = xr.where(lon < 0, lon + 360, lon)
    # 再转换到 -180–180
    lon = xr.where(lon > 180, lon - 360, lon)
    return lon


# Step 1. 加载参考文件确定索引
file_list = sorted(glob.glob(os.path.join(data_dir, "*.nc")))
print(f"找到 {len(file_list)} 个文件.")
if not file_list:
    raise FileNotFoundError("未找到任何 .nc 文件")

ref = xr.open_dataset(file_list[0], decode_cf=True)

# 转换经度范围
lon = normalize_longitude(ref["nav_lon"])
lat = ref["nav_lat"]

# ORAS5有时经纬度是二维网格
if lon.ndim == 2:
    lon = lon[0, :]
if lat.ndim == 2:
    lat = lat[:, 0]

# === 计算索引 ===
lon_mask_np = ((lon >= lon_min) & (lon <= lon_max)).values
lat_mask_np = ((lat >= lat_min) & (lat <= lat_max)).values

if not lon_mask_np.any() or not lat_mask_np.any():
    raise ValueError(f"❌ 未找到满足 lon=[{lon_min},{lon_max}] / lat=[{lat_min},{lat_max}] 的范围，请检查原始经纬度坐标。")

x_indices = np.where(lon_mask_np)[0]
y_indices = np.where(lat_mask_np)[0]

x_start, x_end = x_indices[0], x_indices[-1]
y_start, y_end = y_indices[0], y_indices[-1]

lon_ref = lon.values[x_start:x_end + 1]
lat_ref = lat.values[y_start:y_end + 1]
ref.close()

print(f"✅ 索引范围: y={y_start}:{y_end}, x={x_start}:{x_end}")
print(f"   纬度范围: {lat_ref.min():.2f} ~ {lat_ref.max():.2f}")
print(f"   经度范围: {lon_ref.min():.2f} ~ {lon_ref.max():.2f}")

# Step 2. 批量处理
datasets = []

for fn in tqdm(file_list, desc="裁剪文件"):
    ds = xr.open_dataset(fn, decode_cf=True)
    ds["nav_lon"] = normalize_longitude(ds["nav_lon"])

    if "sosstsst" not in ds:
        ds.close()
        continue

    part = ds.isel(y=slice(y_start, y_end + 1), x=slice(x_start, x_end + 1))
    sst = part["sosstsst"]

    if "_FillValue" in sst.encoding:
        fv = sst.encoding["_FillValue"]
        sst = sst.where(sst != fv, np.nan)

    if "somask" in ds:
        mask = ds["somask"].isel(y=slice(y_start, y_end + 1), x=slice(x_start, x_end + 1))
        sst = sst.where(mask > 0)

    sst_data = sst.values
    if sst_data.ndim == 2:
        sst_data = sst_data[None, :, :]

    out = xr.Dataset(
        {"sosstsst": (["time_counter", "lat", "lon"], sst_data)},
        coords={
            "time_counter": part.get("time_counter", np.arange(sst_data.shape[0])),
            "lat": ("lat", lat_ref),
            "lon": ("lon", lon_ref)
        },
        attrs=ds.attrs
    )
    ds.close()
    datasets.append(out)

# Step 3. 合并时间维
merged = xr.concat(datasets, dim="time_counter", join="override")

# 属性修复
merged["lat"].attrs = {"units": "degrees_north", "standard_name": "latitude"}
merged["lon"].attrs = {"units": "degrees_east", "standard_name": "longitude"}
merged["sosstsst"].attrs.update({
    "long_name": "Sea Surface Temperature",
    "units": "degC"
})
merged.attrs["history"] = "Global cropped (Greenwich-centered, lon -180–180, lat -90–90, macOS)"

# Step 4. 输出文件
os.makedirs(os.path.dirname(output_file), exist_ok=True)
merged.to_netcdf(output_file)
print(f"\n✅ 处理完成！输出文件: {output_file}")
