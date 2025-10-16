import xarray as xr
import os

# ===设置路径===
data_path = "data/raw/ORAS5/sea_surface_temperature"   # 修改为你的路径
output_path = "data/intermediate/sea_surface_temperature"  # 输出Zarr格式路径

# ===批量读取所有Nc文件===
ds = xr.open_mfdataset(
    os.path.join(data_path, "*.nc"),
    combine="nested",
    concat_dim="time_counter",
    chunks="auto"  # 自动按文件原本块对齐
)

# ===数据简单检查===
print(ds)
print(ds['sosstsst'])

# ===保存为Zarr格式===
ds.to_zarr(output_path, mode="w")

print(f"✅ Zarr文件已保存至: {output_path}")
