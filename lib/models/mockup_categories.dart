class MockupCategories {
  static const Map<String, List<String>> categories = {
    'men_clothing': [
      'black_hoodie.png',
      'black_men_back.png',
      'men_back_shirt.jpg',
      'men_black_back_shirt.png',
      'men_black_shirt.png',
      'men_pants_pose2.jpg',
      'men_shirt_pose1.png',
      'men_shorts.jpg',
      'men_swim_shirt.jpg',
      'men_trouser.jpg',
      'men_white_hoodie.jpg',
      'men_white_jacket.jpg',
      'men_white_shirt_pose2.jpg',
      'white_plain_shirt.jpg',
      'white_shirt_back.jpg',
    ],
    'women_clothing': [
      'girl_black_back_hoodie.png',
      'girl_black_shirt.png',
      'girl_black_shirt_pose1.png',
      'girl_dress_2.jpg',
      'girl_jacket.jpg',
      'girl_jacket_2.jpg',
      'girl_jacket_back.jpg',
      'girl_leggings.jpg',
      'girl_pants.jpg',
      'girl_shorts.jpg',
      'girl_sleapwear.jpg',
      'girl_slip_dress.jpg',
      'girl_sweatpants.png',
      'girl_sweatshirt.png',
      'girl_tanktops.jpg',
      'girl_white_back_shirt.png',
      'girl_white_dress.jpg',
      'gitl_shirt.png',
      'white_girl_pose1.jpg',
      'white_pants.jpg',
      'white_pants_pose1.jpg',
      'wome_black_shirt.png',
    ],
    'kids_clothing': [
      'baby_bodysuits.png',
      'kid_boy_sweatshirt.png',
      'kid_shirt_back.jpg',
      'kid_shirt_front.jpg',
      'kid_shirt_front2.jpg',
      'kid_shirt_girl.jpg',
    ],
    'accessories': [
      'back_cap.jpg',
      'cap1.jpg',
      'cap2.jpg',
      'cap2.png',
      'cap_front.jpg',
      'hat1.png',
      'hat_on_girl.png',
      'hat_on_men.png',
      'backpack1.jpg',
      'duffle_bag1.jpg',
      'fanny_bag_2.jpg',
      'tote_1.png',
      'weekender_bag.jpg',
    ],
    'home': [
      'home_apron.jpg',
      'home_journal.jpg',
      'home_mug2.jpg',
      'home_pillow.jpg',
      'home_wallart.jpg',
      'home_white_mug.jpg',
    ],
    'sports': [
      'sports_bottle1.jpg',
      'sports_paddle.jpg',
      'sports_water_bottle.jpg',
    ],
    'tech': [
      'laptop_sleeve2.jpg',
      'phone_16pro.jpg',
      'phone_17pro.png',
      'phone_earphone.jpg',
      'phone_magsafe.jpg',
      'phone_mousepad.jpg',
    ],
    'footwear': ['girl_shoes.jpg', 'men_shoes.jpg', 'shoes_flipflops.jpg'],
    'pets': ['pet0.jpg', 'pet1.jpg', 'pet2.jpg', 'pet3.jpg', 'pet4.jpg'],
  };

  static String getCategory(String fileName) {
    for (var entry in categories.entries) {
      if (entry.value.contains(fileName)) {
        return entry.key;
      }
    }
    return 'other';
  }

  static List<String> getCategoryFiles(String category) {
    return categories[category] ?? [];
  }

  static List<String> getAllCategories() {
    return categories.keys.toList();
  }
}
