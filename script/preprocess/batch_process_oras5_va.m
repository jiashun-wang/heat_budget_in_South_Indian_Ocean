%% batch_process_oras5_sst.m
clear; close all; clc;

%% ===== 路径设置 =====
folderPath_mv = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/meridional_velocity/';
folderPath_mld001 = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/mixed_layer_depth_0_01/';
folderPath_mld003 = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/mixed_layer_depth_0_03/';

newfolderPath = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/meridional_velocity/';
if ~exist(newfolderPath, 'dir')
    mkdir(newfolderPath);
end

%% ===== 获取所有文件 =====
files_mv = dir(fullfile(folderPath_mv, '*.nc'));
ncFilePaths_mv = fullfile({files_mv.folder}, {files_mv.name});
fprintf('共找到 %d 个 mv 的 nc 文件。\n', numel(ncFilePaths_mv));

files_mld001 = dir(fullfile(folderPath_mld001, '*.nc'));
ncFilePaths_mld001 = fullfile({files_mld001.folder}, {files_mld001.name});
fprintf('共找到 %d 个 mld001 的 nc 文件。\n', numel(ncFilePaths_mld001));

files_mld003 = dir(fullfile(folderPath_mld003, '*.nc'));
ncFilePaths_mld003 = fullfile({files_mld003.folder}, {files_mld003.name});
fprintf('共找到 %d 个 mld003 的 nc 文件。\n', numel(ncFilePaths_mld003));

%% ===== 主循环 =====
for k = 1:372
    fprintf('\n===== 正在处理第 %d 个文件 =====\n', k);

    path = ncFilePaths_mv{k};

    % 读取数据
    nav_lon = ncread(path, "nav_lon");
    nav_lat = ncread(path, "nav_lat");
    depthv = ncread(path, "depthv");

    vomecrty = ncread(ncFilePaths_mv{k}, "vomecrty");
    somxl010 = ncread(ncFilePaths_mld001{k}, "somxl010");
    somxl030 = ncread(ncFilePaths_mld003{k}, "somxl030");

    %% ===== 修正区域 =====
    lon_region = [nav_lon(1230:1441,197:499); nav_lon(2:270,197:499)];
    lat_region = [nav_lat(1230:1441,197:499); nav_lat(2:270,197:499)];

    lat = lat_region(1,:);
    lon = lon_region(:,1);

    vomecrty_region = [vomecrty(1230:1441,197:499,:); vomecrty(2:270,197:499,:)];
    somxl010_region = [somxl010(1230:1441,197:499); somxl010(2:270,197:499)];
    somxl030_region = [somxl030(1230:1441,197:499); somxl030(2:270,197:499)];

    %% 混合层平均
    [nx, ny, nz] = size(vomecrty_region);
    vomecrty_mldmean = nan(nx, ny);
    dz = diff([0; depthv]);

    for i = 1:nx
        for j = 1:ny
            mld = somxl010_region(i,j);
            if isnan(mld)
                continue
            end

            idx = find(depthv <= mld);
            if isempty(idx)
                continue
            end

            last_layer = idx(end);
            if last_layer < nz
                top_depth = depthv(last_layer);
                partial_thickness = mld - top_depth;
                w = dz(idx);
                w(end) = partial_thickness;
            else
                w = dz(idx);
            end

            u = squeeze(vomecrty_region(i, j, idx));
            vomecrty_mldmean(i,j) = sum(u .* w) / sum(w);
        end
    end

    %% ===== 保存结果 =====
    outFile = fullfile(newfolderPath, sprintf('mv_mldmean_%03d.nc', k));

    nccreate(outFile, 'lon', 'Dimensions', {'lon', length(lon)}, 'Datatype', 'double');
    nccreate(outFile, 'lat', 'Dimensions', {'lat', length(lat)}, 'Datatype', 'double');
    nccreate(outFile, 'vomecrty_mldmean', 'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');

    ncwrite(outFile, 'lon', lon);
    ncwrite(outFile, 'lat', lat);
    ncwrite(outFile, 'vomecrty_mldmean', vomecrty_mldmean);

    ncwriteatt(outFile, '/', 'description', 'vomecrty_mldmean');
    ncwriteatt(outFile, 'vomecrty_mldmean', 'units', 'm*s^{-1}');
    ncwriteatt(outFile, 'lon', 'units', 'degrees_east');
    ncwriteatt(outFile, 'lat', 'units', 'degrees_north');

    fprintf('✅ 已保存文件：%s\n', outFile);
end

fprintf('\n🎉 所有 372 个文件处理完成！\n');
