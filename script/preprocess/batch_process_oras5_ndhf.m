%% batch_process_oras5_sst.m
clear; close all; clc;

%% ===== 路径设置 =====
% 原始数据路径（输入）
folderPath = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/net_downward_heat_flux/';

% 结果输出路径
newfolderPath = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/net_downward_heat_flux/';

% 如果输出文件夹不存在则创建
if ~exist(newfolderPath, 'dir')
    mkdir(newfolderPath);
end

%% ===== 获取所有文件 =====
files = dir(fullfile(folderPath, '*.nc'));
ncFilePaths = fullfile({files.folder}, {files.name});
fprintf('共找到 %d 个 nc 文件。\n', numel(ncFilePaths));

%% ===== 批量循环处理 =====
for i = 1:372  % 指定范围
    fprintf('🔹 正在处理第 %d / %d 个文件...\n', i, 372);

    path = ncFilePaths{i};

    %% ===== 数据读取 =====
    nav_lon = ncread(path, "nav_lon");
    nav_lat = ncread(path, "nav_lat");

    sohefldo = ncread(path, "sohefldo");

    %% ===== 修正区域 =====
    lon_region = [nav_lon(1230:1441,197:499); nav_lon(2:270,197:499)];
    lat_region = [nav_lat(1230:1441,197:499); nav_lat(2:270,197:499)];

    sohefldo_region = [sohefldo(1230:1441,197:499); sohefldo(2:270,197:499)];
  
    lat = lat_region(1,:);
    lon = lon_region(:,1);
 

    %% ===== 保存结果为 nc 文件 =====
    outFile = fullfile(newfolderPath, sprintf('sohefldo_%03d.nc', i));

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
end

fprintf('🎉 所有文件处理完成！\n');
