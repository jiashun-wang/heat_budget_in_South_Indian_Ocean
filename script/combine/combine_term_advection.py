import os
import xarray as xr
import pandas as pd

# ===== 数据目录 =====
data_dir = '/Volumes/SHARGE DISK/O_Therm/data/processed/term_advection'

# 1. 获取并排序所有 .nc 文件
nc_files = sorted(
    [os.path.join(data_dir, f) for f in os.listdir(data_dir) if f.endswith('.nc')]
)

print(f"找到的文件（共 {len(nc_files)} 个）")
print("预览前5个文件:")
print(nc_files[:5])

# 2. 定义起始年月
start_year = 1960
start_month = 2  # 002 表示 1960年2月

# 3. 读取第一个文件作为经纬度模板
ref_ds = xr.open_dataset(nc_files[0])
ref_lat = ref_ds['lat']
ref_lon = ref_ds['lon']

datasets = []

for f in nc_files:
    file_id = os.path.basename(f).split('_')[-1].split('.')[0]
    month_index = int(file_id) - 2
    date = pd.Timestamp(year=start_year, month=start_month, day=1) + pd.DateOffset(months=month_index)

    ds = xr.open_dataset(f)

    # ⚙️ 统一经纬度网格以忽略微小差异
    ds = ds.assign_coords(lat=ref_lat, lon=ref_lon)

    # 添加时间维度
    ds = ds.expand_dims({'time': [date]})
    datasets.append(ds)

    print(f"已处理文件: {os.path.basename(f)}")

# 4. 拼接为时间维度的 Dataset
combined_ds = xr.concat(
    datasets, 
    dim='time', 
    join='override', 
    compat='override',
    coords='minimal'   # 避免新版本 xarray 冲突
)

print("\n✅ 拼接完成！以下是合并后的数据结构：")
print(combined_ds)

# ===== 保存新文件到 /data/processed/ =====
output_dir = '/Volumes/SHARGE DISK/O_Therm/data/processed'
output_path = os.path.join(output_dir, 'term_advection_merged.nc')

combined_ds.to_netcdf(output_path)

print(f"\n✅ 新文件已保存到: {output_path}")
