clear;close;clc;

% 指定文件夹路径（可以改成你自己的路径）
folderPath = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/sea_surface_temperature/';
% 获取该路径下所有 .nc 文件的信息
files = dir(fullfile(folderPath, '*.nc'));
% 如果需要递归搜索子文件夹中的 .nc 文件，可以使用：
% files = dir(fullfile(folderPath, '**', '*.nc'));
% 拼接成文件的绝对路径
ncFilePaths = fullfile({files.folder}, {files.name});
i = 2;
path1 = ncFilePaths{i};
path2 = ncFilePaths{i+1};
ncdisp(path1)

%% 数据读取

nav_lon = ncread(path1,"nav_lon");
nav_lat = ncread(path1,"nav_lat");

sosstsst1 = ncread(path1,"sosstsst");
sosstsst2 = ncread(path2,"sosstsst");

%% 修正顺序
lon_region = [nav_lon(1230:1442-1,197:499);nav_lon(1+1:270,197:499)];
lat_region = [nav_lat(1230:1442-1,197:499);nav_lat(1+1:270,197:499)];

sosstsst1_region = [sosstsst1(1230:1442-1,197:499);sosstsst1(1+1:270,197:499)];
sosstsst2_region = [sosstsst2(1230:1442-1,197:499);sosstsst2(1+1:270,197:499)];

%% 计算差分——时间差分
sst_delta_t = sosstsst2_region-sosstsst1_region;

%% 计算梯度——空间中心差分

%[dSSTdLat, dSSTdLon] = gradient(sosstsst2_region, lat_region, lon_region);

lat = lat_region(1,:);
lon = lon_region(:,1);

[sst_delta_lat, sst_delta_lon] = gradient(sosstsst2_region, lat, lon);

R = 6371e3;

dy = 2*pi*R/360;%纬度方向上 每 1° 的弧长（不随纬度变化）
dx = 2*pi*R/360* cosd(lat);%经度方向上 每 1° 的弧长（随纬度变化）

dT_dy = sst_delta_lat / dy;                  % °C per m
dT_dx = sst_delta_lon ./ dx;   % °C per m

%% 保存结果为 nc 文件

% 输出文件路径（可自行修改保存目录）
newfolderPath = "/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/sea_surface_temperature";
outFile = fullfile(newfolderPath, sprintf('sst_delta_%03d.nc', i));

% 获取维度大小
[nx, ny] = size(sst_delta_t);

% 创建维度（这里分别用 lon 和 lat 的长度作为维度）
nccreate(outFile, 'lon', 'Dimensions', {'lon', length(lon)}, 'Datatype', 'double');
nccreate(outFile, 'lat', 'Dimensions', {'lat', length(lat)}, 'Datatype', 'double');

nccreate(outFile, 'dT_dy', 'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');
nccreate(outFile, 'dT_dx', 'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');
nccreate(outFile, 'sst_delta_t',   'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');
nccreate(outFile, 'index_i',       'Dimensions', {'scalar', 1}, 'Datatype', 'int32');

% 写入数据
ncwrite(outFile, 'lon', lon);
ncwrite(outFile, 'lat', lat);
ncwrite(outFile, 'dT_dy', dT_dy);
ncwrite(outFile, 'dT_dx', sst_delta_lon);
ncwrite(outFile, 'sst_delta_t', sst_delta_t);
ncwrite(outFile, 'index_i', i);

% 添加属性（可选）
ncwriteatt(outFile, '/', 'description', 'SST spatial and temporal differences');
ncwriteatt(outFile, 'dT_dy', 'units', 'K/m');
ncwriteatt(outFile, 'dT_dx', 'units', 'K/m');
ncwriteatt(outFile, 'sst_delta_t', 'units', 'K/month');
ncwriteatt(outFile, 'lon', 'units', 'degrees_east');
ncwriteatt(outFile, 'lat', 'units', 'degrees_north');

fprintf('✅ 已保存文件：%s\n', outFile);
