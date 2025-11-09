%% batch_process_oras5_sst.m
clear; close all; clc;

%% ===== 路径设置 =====
% 原始数据路径（输入）
folderPath = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/sea_surface_temperature/';

% 结果输出路径
newfolderPath = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/sea_surface_temperature/';

% 如果输出文件夹不存在则创建
if ~exist(newfolderPath, 'dir')
    mkdir(newfolderPath);
end

%% ===== 获取所有文件 =====
files = dir(fullfile(folderPath, '*.nc'));
ncFilePaths = fullfile({files.folder}, {files.name});
fprintf('共找到 %d 个 nc 文件。\n', numel(ncFilePaths));

%% ===== 批量循环处理 =====
for i = 2:372  % 指定范围
    fprintf('🔹 正在处理第 %d / %d 个文件...\n', i, 372);

    % 当前文件和下一文件
    path1 = ncFilePaths{i-1};
    path2 = ncFilePaths{i};

    %% ===== 数据读取 =====
    nav_lon = ncread(path1, "nav_lon");
    nav_lat = ncread(path1, "nav_lat");

    sosstsst1 = ncread(path1, "sosstsst");
    sosstsst2 = ncread(path2, "sosstsst");

    %% ===== 修正区域 =====
    lon_region = [nav_lon(1230:1441,197:499); nav_lon(2:270,197:499)];
    lat_region = [nav_lat(1230:1441,197:499); nav_lat(2:270,197:499)];

    sosstsst1_region = [sosstsst1(1230:1441,197:499); sosstsst1(2:270,197:499)];
    sosstsst2_region = [sosstsst2(1230:1441,197:499); sosstsst2(2:270,197:499)];

    %% ===== 时间差分 =====
    sst_delta_t = sosstsst2_region - sosstsst1_region;

    %% ===== 空间梯度 =====
    lat = lat_region(1,:);
    lon = lon_region(:,1);


    [sst_delta_lat, sst_delta_lon] = gradient(sosstsst2_region, lat, lon);

    R = 6371e3;

    dy = 2*pi*R/360;%纬度方向上 每 1° 的弧长（不随纬度变化）
    dx = 2*pi*R/360* cosd(lat);%经度方向上 每 1° 的弧长（随纬度变化）

    dT_dy = sst_delta_lat / dy;                  % °C per m
    dT_dx = sst_delta_lon ./ dx;   % °C per m
    %% ===== 保存结果为 nc 文件 =====
    outFile = fullfile(newfolderPath, sprintf('sst_delta_%03d.nc', i));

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
    ncwrite(outFile, 'dT_dx', dT_dx);
    ncwrite(outFile, 'sst_delta_t', sst_delta_t);
    ncwrite(outFile, 'index_i', i);

    % 添加属性（可选）
    ncwriteatt(outFile, '/', 'description', 'SST spatial and temporal differences');
    ncwriteatt(outFile, 'dT_dy', 'units', 'K/m');
    ncwriteatt(outFile, 'dT_dx', 'units', 'K/m');
    ncwriteatt(outFile, 'sst_delta_t', 'units', 'K');
    ncwriteatt(outFile, 'lon', 'units', 'degrees_east');
    ncwriteatt(outFile, 'lat', 'units', 'degrees_north');

    fprintf('✅ 已保存文件：%s\n', outFile);
end

fprintf('🎉 所有文件处理完成！\n');
