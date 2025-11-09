%% 开始
clear; close; clc

%% ===== 路径设置 =====
% 原始数据路径（输入）
Path_mv = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/meridional_velocity/';
Path_zv = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/zonal_velocity/';
Path_sst = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/sea_surface_temperature/';

% 结果输出路径
newfolderPath = '/Volumes/SHARGE DISK/O_Therm/data/processed/term_advection';

% 如果输出文件夹不存在则创建
if ~exist(newfolderPath, 'dir')
    mkdir(newfolderPath);
end

%% ===== 获取所有文件 =====
files_mv = dir(fullfile(Path_mv, '*.nc'));
ncFilePaths_mv = fullfile({files_mv.folder}, {files_mv.name});
fprintf('共找到 %d 个 mv 的 nc 文件。\n', numel(ncFilePaths_mv));

files_zv = dir(fullfile(Path_zv, '*.nc'));
ncFilePaths_zv = fullfile({files_zv.folder}, {files_zv.name});
fprintf('共找到 %d 个 zv 的 nc 文件。\n', numel(ncFilePaths_zv));

files_sst = dir(fullfile(Path_sst, '*.nc'));
ncFilePaths_sst = fullfile({files_sst.folder}, {files_sst.name});
fprintf('共找到 %d 个 sst 的 nc 文件。\n', numel(ncFilePaths_sst));

%% ===== 主循环 =====
for i = 2:372
    fprintf('\n===== 处理第 %d 个文件 =====\n', i);

    % 读取坐标信息（只需要一次即可，但这里每次都读也可以）
    lat = ncread(ncFilePaths_sst{i-1}, "lat");
    lon = ncread(ncFilePaths_sst{i-1}, "lon");

    % 读取梯度与流速
    dT_dy = ncread(ncFilePaths_sst{i-1}, "dT_dy");
    dT_dx = ncread(ncFilePaths_sst{i-1}, "dT_dx");

    vomecrty_mldmean = ncread(ncFilePaths_mv{i}, "vomecrty_mldmean");
    vozocrtx_mldmean = ncread(ncFilePaths_zv{i}, "vozocrtx_mldmean");

    % 计算平流项
    term_adv = -dT_dy .* vomecrty_mldmean - dT_dx .* vozocrtx_mldmean;

    %% ===== 保存结果为 nc 文件 =====
    outFile = fullfile(newfolderPath, sprintf('term_adv_%03d.nc', i));

    nccreate(outFile, 'lon', 'Dimensions', {'lon', length(lon)}, 'Datatype', 'double');
    nccreate(outFile, 'lat', 'Dimensions', {'lat', length(lat)}, 'Datatype', 'double');
    nccreate(outFile, 'term_adv', 'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');

    % 写入数据
    ncwrite(outFile, 'lon', lon);
    ncwrite(outFile, 'lat', lat);
    ncwrite(outFile, 'term_adv', term_adv);

    % 添加属性（可选）
    ncwriteatt(outFile, '/', 'description', 'term_adv');
    ncwriteatt(outFile, 'term_adv', 'units', 'theta/s');
    ncwriteatt(outFile, 'lon', 'units', 'degrees_east');
    ncwriteatt(outFile, 'lat', 'units', 'degrees_north');

    fprintf('✅ 已保存文件：%s\n', outFile);
end

fprintf('\n🎉 所有文件处理完成！\n');
