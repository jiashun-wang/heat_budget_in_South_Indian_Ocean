import xarray as xr
import os
import warnings

# === 忽略非关键警告 ===
warnings.filterwarnings("ignore", message="Consolidated metadata is currently not part")

# === 开启未来安全选项（防止 FutureWarning）===
xr.set_options(use_new_combine_kwarg_defaults=True)

# === 设置路径 ===
data_path = "data/raw/ORAS5/zonal_velocity"   # 原始 nc 文件路径
output_path = "data/intermediate/zonal_velocity"  # 输出 Zarr 目录

# === 批量读取所有 Nc 文件 ===
ds = xr.open_mfdataset(
    os.path.join(data_path, "*.nc"),
    combine="nested",
    concat_dim="time_counter",
    coords="minimal",        # 明确坐标策略（防止未来版本行为变化）
    chunks="auto"            # 自动按原分块读取
)

# === 数据检查 ===
print(ds)
print(ds["vozocrtx"])

# === 在保存前重新统一分块 ===
# ⚙️ 防止 Zarr 报 "requires uniform chunk sizes" 错误
# ✅ 统一分块建议: time_counter=1, depthu=15, y=256, x=256
if "vozocrtx" in ds:
    ds["vozocrtx"] = ds["vozocrtx"].chunk({
        "time_counter": 1,
        "depthu": 15,
        "y": 256,
        "x": 256
    })

# 也可以统一整个 ds 的块配置
ds = ds.chunk({
    "time_counter": 1,
    "depthu": 15,
    "y": 256,
    "x": 256
})

print("✅ 已统一分块结构，可安全写入 Zarr 格式")

# === 保存为 Zarr 格式 ===
ds.to_zarr(output_path, mode="w")

print(f"✅ Zarr 文件已保存至: {output_path}")
