%% batch_process_oras5_sst.m
clear; close all; clc;

%% ===== 路径设置 =====
% 原始数据路径（输入）
folderPath_zv = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/zonal_velocity/';
folderPath_mld001 = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/mixed_layer_depth_0_01/';
folderPath_mld003 = '/Volumes/SHARGE DISK/O_Therm/data/raw/ORAS5/mixed_layer_depth_0_03/';

% 结果输出路径
newfolderPath = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/zonal_velocity/';

% 如果输出文件夹不存在则创建
if ~exist(newfolderPath, 'dir')
    mkdir(newfolderPath);
end

%% ===== 获取所有文件 =====
files_zv = dir(fullfile(folderPath_zv, '*.nc'));
ncFilePaths_zv = fullfile({files_zv.folder}, {files_zv.name});
fprintf('共找到 %d 个 zv 的 nc 文件。\n', numel(ncFilePaths_zv));

files_mld001 = dir(fullfile(folderPath_mld001, '*.nc'));
ncFilePaths_mld001 = fullfile({files_mld001.folder}, {files_mld001.name});
fprintf('共找到 %d 个 mld001 的 nc 文件。\n', numel(ncFilePaths_mld001));

files_mld003 = dir(fullfile(folderPath_mld003, '*.nc'));
ncFilePaths_mld003 = fullfile({files_mld003.folder}, {files_mld003.name});
fprintf('共找到 %d 个 mld003 的 nc 文件。\n', numel(ncFilePaths_mld003));

%%
k = 1;
path = ncFilePaths_zv{k};
ncdisp(path)


% 读取数据
nav_lon = ncread(path, "nav_lon");
nav_lat = ncread(path, "nav_lat");
depthu = ncread(path, "depthu");

vozocrtx = ncread(ncFilePaths_zv{k}, "vozocrtx");
somxl010 = ncread(ncFilePaths_mld001{k}, "somxl010");
somxl030 = ncread(ncFilePaths_mld003{k}, "somxl030");

%% ===== 修正区域 =====
lon_region = [nav_lon(1230:1441,197:499); nav_lon(2:270,197:499)];
lat_region = [nav_lat(1230:1441,197:499); nav_lat(2:270,197:499)];

lat = lat_region(1,:);
lon = lon_region(:,1);

vozocrtx_region = [vozocrtx(1230:1441,197:499,:); vozocrtx(2:270,197:499,:)];
somxl010_region = [somxl010(1230:1441,197:499); somxl010(2:270,197:499)];
somxl030_region = [somxl030(1230:1441,197:499); somxl030(2:270,197:499)];


%% 混合层平均
% 初始化
[nx, ny, nz] = size(vozocrtx_region);
vozocrtx_mldmean = nan(nx, ny);  % 输出矩阵

% 计算每层厚度（假设 depthu 为层中心深度）
dz = diff([0; depthu]);  % 第一层厚度 = depthu(1) - 0

for i = 1:nx
    for j = 1:ny
        mld = somxl010_region(i,j);
        if isnan(mld)
            continue  % 跳过缺失值
        end

        % 找出在混合层深度以内的层
        idx = find(depthu <= mld);
        if isempty(idx)
            continue
        end

        % 如果混合层深度落在某一层中间，可截取部分厚度
        last_layer = idx(end);
        if last_layer < nz
            % 该层顶部深度
            top_depth = depthu(last_layer);
            % 混合层到底部深度 = mld
            partial_thickness = mld - top_depth;
            % 实际参与平均的厚度数组
            w = dz(idx);
            % 最后一层只取部分厚度
            w(end) = partial_thickness;
        else
            w = dz(idx);
        end

        % 提取该格点在这些层的速度值
        u = squeeze(vozocrtx_region(i, j, idx));

        % 加权平均（按层厚度）
        vozocrtx_mldmean(i,j) = sum(u .* w) / sum(w);
    end
end



%% ===== 保存结果为 nc 文件 =====
outFile = fullfile(newfolderPath, sprintf('zv_mldmean_%03d.nc', k));

nccreate(outFile, 'lon', 'Dimensions', {'lon', length(lon)}, 'Datatype', 'double');
nccreate(outFile, 'lat', 'Dimensions', {'lat', length(lat)}, 'Datatype', 'double');
nccreate(outFile, 'vozocrtx_mldmean',   'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');

% 写入数据
ncwrite(outFile, 'lon', lon);
ncwrite(outFile, 'lat', lat);
ncwrite(outFile, 'vozocrtx_mldmean', vozocrtx_mldmean);

% 添加属性（可选）
ncwriteatt(outFile, '/', 'description', 'vozocrtx_mldmean');
ncwriteatt(outFile, 'vozocrtx_mldmean', 'units', 'm*s^{-1}');
ncwriteatt(outFile, 'lon', 'units', 'degrees_east');
ncwriteatt(outFile, 'lat', 'units', 'degrees_north');

fprintf('✅ 已保存文件：%s\n', outFile);