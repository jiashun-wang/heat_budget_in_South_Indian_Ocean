%% 开始
clear;close;clc

%% ===== 路径设置 =====
% 原始数据路径（输入）
Path_ndhf = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/net_downward_heat_flux/';
Path_mld001 = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/mixed_layer_depth_0_01/';
Path_mld003 = '/Volumes/SHARGE DISK/O_Therm/data/intermediate/ORAS5/mixed_layer_depth_0_03/';

% 结果输出路径
newfolderPath = '/Volumes/SHARGE DISK/O_Therm/data/processed/term_flux';

% 如果输出文件夹不存在则创建
if ~exist(newfolderPath, 'dir')
    mkdir(newfolderPath);
end
%% ===== 获取所有文件 =====
files_ndhf = dir(fullfile(Path_ndhf, '*.nc'));
ncFilePaths_ndhf = fullfile({files_ndhf.folder}, {files_ndhf.name});
fprintf('共找到 %d 个 ndhf 的 nc 文件。\n', numel(ncFilePaths_ndhf));

files_mld001 = dir(fullfile(Path_mld001, '*.nc'));
ncFilePaths_mld001 = fullfile({files_mld001.folder}, {files_mld001.name});
fprintf('共找到 %d 个 mld001 的 nc 文件。\n', numel(ncFilePaths_mld001));

files_mld003 = dir(fullfile(Path_mld003, '*.nc'));
ncFilePaths_mld003 = fullfile({files_mld003.folder}, {files_mld003.name});
fprintf('共找到 %d 个 mld003 的 nc 文件。\n', numel(ncFilePaths_mld003));

%%

i = 1;
ncdisp(ncFilePaths_ndhf{i})

sohefldo = ncread(ncFilePaths_ndhf{i}, "sohefldo");
somxl010 = ncread(ncFilePaths_mld001{i}, "somxl010");
somxl030 = ncread(ncFilePaths_mld003{i}, "somxl030");

lat = ncread(ncFilePaths_ndhf{i}, "lat");
lon = ncread(ncFilePaths_ndhf{i}, "lon");

rho0=1025;cp=3940;


term_flux001 = sohefldo./(somxl010.*rho0.*cp);
term_flux003 = sohefldo./(somxl030.*rho0.*cp);


%% ===== 保存结果为 nc 文件 =====
outFile = fullfile(newfolderPath, sprintf('term_flux_%03d.nc', i));

nccreate(outFile, 'lon', 'Dimensions', {'lon', length(lon)}, 'Datatype', 'double');
nccreate(outFile, 'lat', 'Dimensions', {'lat', length(lat)}, 'Datatype', 'double');
nccreate(outFile, 'term_flux001',   'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');
nccreate(outFile, 'term_flux003',   'Dimensions', {'lon', length(lon), 'lat', length(lat)}, 'Datatype', 'double');



% 写入数据
ncwrite(outFile, 'lon', lon);
ncwrite(outFile, 'lat', lat);
ncwrite(outFile, 'term_flux001', term_flux001);
ncwrite(outFile, 'term_flux003', term_flux003);

% 添加属性（可选）
ncwriteatt(outFile, '/', 'description', 'term_flux');
ncwriteatt(outFile, 'term_flux001', 'units', 'theta/s');
ncwriteatt(outFile, 'term_flux003', 'units', 'theta/s');
ncwriteatt(outFile, 'lon', 'units', 'degrees_east');
ncwriteatt(outFile, 'lat', 'units', 'degrees_north');

fprintf('✅ 已保存文件：%s\n', outFile);