/// A city the user can pick when GPS is not available.
///
/// We use a fixed list because the Aladhan city search also returns times for
/// city names that do not exist, so a typing mistake would show wrong times.
class City {
  const City(this.name, this.latitude, this.longitude);

  final String name;
  final double latitude;
  final double longitude;

  static City? byName(String? name) {
    for (final city in pakistanCities) {
      if (city.name == name) return city;
    }
    return null;
  }
}

const List<City> pakistanCities = [
  City('Abbottabad', 34.15, 73.22),
  City('Bahawalpur', 29.40, 71.68),
  City('Chitral', 35.85, 71.79),
  City('Dera Ghazi Khan', 30.06, 70.63),
  City('Dera Ismail Khan', 31.83, 70.90),
  City('Faisalabad', 31.42, 73.08),
  City('Gilgit', 35.92, 74.31),
  City('Gujranwala', 32.16, 74.19),
  City('Gujrat', 32.57, 74.08),
  City('Gwadar', 25.12, 62.33),
  City('Hyderabad', 25.40, 68.37),
  City('Islamabad', 33.68, 73.05),
  City('Jhelum', 32.93, 73.73),
  City('Karachi', 24.86, 67.01),
  City('Lahore', 31.55, 74.34),
  City('Larkana', 27.56, 68.21),
  City('Mardan', 34.20, 72.04),
  City('Mingora (Swat)', 34.78, 72.36),
  City('Mirpur', 33.15, 73.75),
  City('Multan', 30.20, 71.47),
  City('Muzaffarabad', 34.37, 73.47),
  City('Nawabshah', 26.25, 68.41),
  City('Peshawar', 34.01, 71.58),
  City('Quetta', 30.18, 66.98),
  City('Rahim Yar Khan', 28.42, 70.30),
  City('Rawalpindi', 33.60, 73.05),
  City('Sahiwal', 30.67, 73.11),
  City('Sargodha', 32.08, 72.67),
  City('Sialkot', 32.49, 74.53),
  City('Skardu', 35.30, 75.63),
  City('Sukkur', 27.71, 68.85),
  City('Turbat', 26.00, 63.05),
];
