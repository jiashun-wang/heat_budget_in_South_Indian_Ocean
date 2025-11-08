clear;close;clc;

% 指定文件夹路径（可以改成你自己的路径）
folderPath = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/net_downward_heat_flux/';
% 获取该路径下所有 .nc 文件的信息
files = dir(fullfile(folderPath, '*.nc'));
% 如果需要递归搜索子文件夹中的 .nc 文件，可以使用：
% files = dir(fullfile(folderPath, '**', '*.nc'));
% 拼接成文件的绝对路径
ncFilePaths = fullfile({files.folder}, {files.name});
i = 2-1;
path1 = ncFilePaths{i};

ncdisp(path1)

%% 数据读取

nav_lon = ncread(path1,"nav_lon");
nav_lat = ncread(path1,"nav_lat");

sohefldo = ncread(path1,"sohefldo");

%% 修正顺序
lon_region = [nav_lon(1230:1442-1,197:499);nav_lon(1+1:270,197:499)];
lat_region = [nav_lat(1230:1442-1,197:499);nav_lat(1+1:270,197:499)];

sohefldo_region = [sohefldo(1230:1442-1,197:499);sohefldo(1+1:270,197:499)];

lat = lat_region(1,:);
lon = lon_region(:,1);

%% 保存结果为 nc 文件

% 输出文件路径（可自行修改保存目录）
newfolderPath = "/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/net_downward_heat_flux";
outFile = fullfile(newfolderPath, sprintf('sohefldo_%03d.nc', i));

% 获取维度大小
[nx, ny] = size(sohefldo_region);

% 创建维度（这里分别用 lon 和 lat 的长度作为维度）
nccreate(outFile, 'lon', 'Dimensions', {'lon', length(lon)}, 'Datatype', 'double');
nccreate(outFile, 'lat', 'Dimensions', {'lat', length(lat)}, 'Datatype', 'double');
nccreate(outFile, 'sohefldo',   'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');
nccreate(outFile, 'index_i',       'Dimensions', {'scalar', 1}, 'Datatype', 'int32');

% 写入数据
ncwrite(outFile, 'lon', lon);
ncwrite(outFile, 'lat', lat);
ncwrite(outFile, 'sohefldo', sohefldo_region);
ncwrite(outFile, 'index_i', i);

% 添加属性（可选）
ncwriteatt(outFile, '/', 'description', 'net_downward_heat_flux');
ncwriteatt(outFile, 'sohefldo', 'units', 'W*m^{-2}');
ncwriteatt(outFile, 'lon', 'units', 'degrees_east');
ncwriteatt(outFile, 'lat', 'units', 'degrees_north');

fprintf('✅ 已保存文件：%s\n', outFile);
