import cdsapi

c = cdsapi.Client(timeout=300)

# Uncomment years as required

years = [
#    '1960', '1961', '1962', 
#    '1963', 
    '1964', 
#    '1965',
#    '1966', '1967', '1968', 
#    '1969', '1970', '1971',
#    '1972', '1973', '1974', 
#    '1975', '1976', '1977',
#    '1978', '1979', 
#    '1980', '1981',
#    '1982', '1983', '1984',
#    '1985', '1986', '1987',
#    '1988', '1989', '1990',
#    '1991', '1992', '1993',
#    '1994', '1995', '1996',
#    '1997', '1998', '1999',
#    '2000', '2001', '2002',
#    '2003', '2004', '2005',
#    '2006', '2007', '2008',
#    '2009', '2010', '2011',
#    '2012', '2013', '2014',
#    '2015', '2016', '2017',
#    '2018', '2019', '2020',
#    '2021', '2022'
]

# Retrieve all months for a given year.
months = ['01', '02', '03',
          '04', '05', '06',
          '07', '08', '09',
          '10', '11', '12']

# select your variable; name must be a valid ERA5 CDS API name.
variables = [
#    "potential_temperature",
#    "salinity",
    "zonal_velocity",
#    "meridional_velocity",
#    "sea_surface_temperature",
#    "sea_surface_salinity",
#    "sea_surface_height",
#    "mixed_layer_depth_0_03",
#    "mixed_layer_depth_0_01",
#    "net_upward_water_flux",
#    "net_downward_heat_flux",
#    "zonal_wind_stress",
#    "meridional_wind_stress",
#    "ocean_heat_content_for_the_upper_300m",
#    "depth_of_14_c_isotherm",
#    "depth_of_17_c_isotherm",
#    "depth_of_20_c_isotherm",
#    "depth_of_26_c_isotherm",
#    "depth_of_28_c_isotherm",
]

for var in variables:
    for yr in years:
        c.retrieve(
            'reanalysis-oras5',
            {
                'product_type': ['consolidated', 'operational'],
                'vertical_resolution': ['single_level', 'all_levels'],
                'variable': var,
                'year': yr,
                'month': months,
                'format': 'zip',
            },
            "ORAS5" + "_" + var + "_" + yr + ".zip"
        )
