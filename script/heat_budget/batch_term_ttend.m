%% 开始
clear; close; clc

%% ===== 路径设置 =====
% 原始数据路径（输入）
Path = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/sea_surface_temperature/';

% 结果输出路径
newfolderPath = '/Volumes/SHARGE DISK/O_Therm/data/processed/term_ttend';

% 如果输出文件夹不存在则创建
if ~exist(newfolderPath, 'dir')
    mkdir(newfolderPath);
end

%% ===== 获取所有文件 =====
files = dir(fullfile(Path, '*.nc'));
ncFilePaths = fullfile({files.folder}, {files.name});
fprintf('共找到 %d 个 nc 文件。\n', numel(ncFilePaths));

%% ===== 主循环 =====
for i = 1:371
    fprintf('正在处理第 %d 个文件...\n', i);

    % 读取数据
    lat = ncread(ncFilePaths{i}, "lat");
    lon = ncread(ncFilePaths{i}, "lon");
    sst_delta_t = ncread(ncFilePaths{i}, "sst_delta_t");

    % 计算
    term_t_tend = sst_delta_t ./ (30 * 24 * 60 * 60);  % 转换为每秒变化率

    % ===== 保存结果为 nc 文件 =====
    outFile = fullfile(newfolderPath, sprintf('term_ttend_%03d.nc', i + 1));

    % 创建变量
    nccreate(outFile, 'lon', 'Dimensions', {'lon', length(lon)}, 'Datatype', 'double');
    nccreate(outFile, 'lat', 'Dimensions', {'lat', length(lat)}, 'Datatype', 'double');
    nccreate(outFile, 'term_t_tend', 'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');

    % 写入数据
    ncwrite(outFile, 'lon', lon);
    ncwrite(outFile, 'lat', lat);
    ncwrite(outFile, 'term_t_tend', term_t_tend);

    % 添加属性
    ncwriteatt(outFile, '/', 'description', 'term_t_tend');
    ncwriteatt(outFile, 'term_t_tend', 'units', 'theta/s');
    ncwriteatt(outFile, 'lon', 'units', 'degrees_east');
    ncwriteatt(outFile, 'lat', 'units', 'degrees_north');

    fprintf('✅ 已保存文件：%s\n', outFile);
end

fprintf('🎉 所有 371 个文件已处理完成！\n');
