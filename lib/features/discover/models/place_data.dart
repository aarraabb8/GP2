class PlaceData {
  final String id, name, region, category, image, price, rating, description;
  const PlaceData(this.id, this.name, this.region, this.category, this.image, this.price, this.rating, this.description);
}

// Demo content to reproduce the Figma layout; prices and ratings are placeholders.
const demoPlaces = <PlaceData>[
  PlaceData('rum','Wadi Rum Sunset','Wadi Rum, Aqaba','Camping','assets/images/discover/wadi_rum_dunes.png','38','4.9','Golden dunes and dramatic desert landscapes at sunset.'),
  PlaceData('dana','Dana Village Trail','Tafilah','Hiking','assets/images/discover/dana_village.png','30','4.8','Explore traditional stone villages and mountain scenery.'),
  PlaceData('ajloun','Ajloun Forest Walk','Ajloun','Hiking','assets/images/discover/ajloun_forest.png','22','4.7','Wander through the peaceful green forests of Ajloun.'),
  PlaceData('mujib','Mujib Siq Trail','Madaba','Hiking','assets/images/discover/mujib_siq.png','35','4.8','A striking canyon route with flowing turquoise water.'),
  PlaceData('petra','Petra Hidden Siq','Wadi Musa','Culture','assets/images/discover/petra_siq.png','25','4.9','A quiet side canyon, walked at sunrise with a local guide.'),
  PlaceData('deadsea','Dead Sea Sunrise','Dead Sea','Nature','assets/images/discover/dead_sea.png','28','4.6','Soft sunrise light across the Dead Sea shore.'),
];
