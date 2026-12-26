import 'dart:async';
import 'package:flutter/material.dart';
import '../models/category_model.dart';
import 'waypoints_screen.dart';
import '../models/nearby_place.dart';
import '../widgets/nearby_places_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedVehicle = 'Car';
  final List<String> _selectedSubCategories = [];
  final Map<String, NearbyPlace> _selectedPlaces = {};

  Future<void> _pickPlace(SubCategoryItem sub) async {
    final place = await showModalBottomSheet<NearbyPlace>(
      context: context,
      isScrollControlled: true,
      builder: (_) => NearbyPlacesSheet(
          subcategory: sub.title, current: _selectedPlaces[sub.title]),
    );
    if (place == null || !mounted) return;
    final duplicate = _selectedPlaces.entries
        .any((e) => e.key != sub.title && e.value.placeId == place.placeId);
    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${place.name} is already in your journey.')));
      return;
    }
    setState(() {
      sub.isSelected = true;
      _selectedPlaces[sub.title] = place;
      if (!_selectedSubCategories.contains(sub.title)) {
        _selectedSubCategories.add(sub.title);
      }
    });
  }
  final TextEditingController _searchController = TextEditingController();

  // Banner State & Controllers
  int _currentBannerIndex = 0;
  final PageController _pageController = PageController();
  Timer? _bannerTimer;

  final List<String> _bannerImages = [
    'assets/images/Banner.png',
    'assets/images/Banner2.jpg',
  ];

  // Design System Colors
  static const Color primaryNavy = Color(0xFF0D2240);
  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color tealSoft = Color(0xFFE8F4F4);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textLight = Colors.white;
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  // ප්‍රධාන කැටගරි 20 ලැයිස්තුව
  final List<MainCategoryItem> _mainCategories = [
    MainCategoryItem(
      title: 'Fuel & Energy',
      icon: Icons.local_gas_station_rounded,
      bgColor: const Color(0xFFFFF1E3),
      borderColor: const Color(0xFFFBDDBC),
      contentColor: const Color(0xFFF28C28),
      subCategories: [
        SubCategoryItem(title: 'Fuel Station (Petrol/Diesel)'),
        SubCategoryItem(title: 'EV Charging Station'),
        SubCategoryItem(title: 'Gas Cylinder (LP Gas) Outlet'),
      ],
    ),
    MainCategoryItem(
      title: 'Banking',
      icon: Icons.atm_rounded,
      bgColor: const Color(0xFFE6F0F7),
      borderColor: const Color(0xFFCFE0EC),
      contentColor: const Color(0xFF0D2240),
      subCategories: [
        SubCategoryItem(title: 'ATM'),
        SubCategoryItem(title: 'Bank Branch'),
        SubCategoryItem(title: 'Currency Exchange'),
      ],
    ),
    MainCategoryItem(
      title: 'Groceries',
      icon: Icons.shopping_cart_outlined,
      bgColor: const Color(0xFFE4ECF9),
      borderColor: const Color(0xFFCFDBF0),
      contentColor: const Color(0xFF0D2240),
      subCategories: [
        SubCategoryItem(title: 'Supermarket'),
        SubCategoryItem(title: 'Mini Mart / Grocery'),
        SubCategoryItem(title: 'Organic Produce Store'),
      ],
    ),
    MainCategoryItem(
      title: 'Healthcare',
      icon: Icons.local_hospital_outlined,
      bgColor: const Color(0xFFE7F4EA),
      borderColor: const Color(0xFFCFE6D5),
      contentColor: const Color(0xFF2E7D32),
      subCategories: [
        SubCategoryItem(title: 'Pharmacy / Medical Store'),
        SubCategoryItem(title: 'Hospital / Medical Center'),
        SubCategoryItem(title: 'Dental Clinic / Lab'),
      ],
    ),
    MainCategoryItem(
      title: 'Food & Dining',
      icon: Icons.restaurant_rounded,
      bgColor: const Color(0xFFFADBD8),
      borderColor: const Color(0xFFF5B7B1),
      contentColor: const Color(0xFFC0392B),
      subCategories: [
        SubCategoryItem(title: 'Restaurant / Dine-in'),
        SubCategoryItem(title: 'Café & Bakery'),
        SubCategoryItem(title: 'Fast Food / Takeaway'),
      ],
    ),
    MainCategoryItem(
      title: 'Vehicle Care',
      icon: Icons.local_car_wash_rounded,
      bgColor: const Color(0xFFEBF5FB),
      borderColor: const Color(0xFFAED6F1),
      contentColor: const Color(0xFF2E86C1),
      subCategories: [
        SubCategoryItem(title: 'Car Wash & Detailing'),
        SubCategoryItem(title: 'Service & Repair Center'),
        SubCategoryItem(title: 'Tyre Shop & Puncture'),
      ],
    ),
    MainCategoryItem(
      title: 'Courier',
      icon: Icons.local_shipping_rounded,
      bgColor: const Color(0xFFE8F8F5),
      borderColor: const Color(0xFFA3E4D7),
      contentColor: const Color(0xFF16A085),
      subCategories: [
        SubCategoryItem(title: 'Post Office'),
        SubCategoryItem(title: 'Courier Hub'),
        SubCategoryItem(title: 'Document Drop-off'),
      ],
    ),
    MainCategoryItem(
      title: 'Stationery',
      icon: Icons.menu_book_rounded,
      bgColor: const Color(0xFFF4ECF7),
      borderColor: const Color(0xFFD7BDE2),
      contentColor: const Color(0xFF8E44AD),
      subCategories: [
        SubCategoryItem(title: 'Bookshop'),
        SubCategoryItem(title: 'Printing & Stationery'),
        SubCategoryItem(title: 'Tech Accessories'),
      ],
    ),
    MainCategoryItem(
      title: 'Personal Care',
      icon: Icons.content_cut_rounded,
      bgColor: const Color(0xFFFCE4EC),
      borderColor: const Color(0xFFF8BBD0),
      contentColor: const Color(0xFFC2185B),
      subCategories: [
        SubCategoryItem(title: 'Hair Salon / Barber'),
        SubCategoryItem(title: 'Beauty Parlour / Spa'),
        SubCategoryItem(title: 'Cosmetics Store'),
      ],
    ),
    MainCategoryItem(
      title: 'Hardware',
      icon: Icons.build_rounded,
      bgColor: const Color(0xFFEAEDED),
      borderColor: const Color(0xFFD0D3D4),
      contentColor: const Color(0xFF5D6D7E),
      subCategories: [
        SubCategoryItem(title: 'Hardware Store'),
        SubCategoryItem(title: 'Electrical & Lighting'),
        SubCategoryItem(title: 'Plumbing & Sanitary'),
      ],
    ),
    MainCategoryItem(
      title: 'Clothing',
      icon: Icons.checkroom_rounded,
      bgColor: const Color(0xFFFEF9E7),
      borderColor: const Color(0xFFFCF3CF),
      contentColor: const Color(0xFFD4AC0D),
      subCategories: [
        SubCategoryItem(title: 'Clothing Boutique'),
        SubCategoryItem(title: 'Footwear Store'),
        SubCategoryItem(title: 'Tailor Shop'),
      ],
    ),
    MainCategoryItem(
      title: 'Public Transit',
      icon: Icons.directions_bus_rounded,
      bgColor: const Color(0xFFE5E8E8),
      borderColor: const Color(0xFFBDC3C7),
      contentColor: const Color(0xFF34495E),
      subCategories: [
        SubCategoryItem(title: 'Bus Station / Stand'),
        SubCategoryItem(title: 'Railway Station'),
        SubCategoryItem(title: 'Taxi / Three-Wheeler Stand'),
      ],
    ),
    MainCategoryItem(
      title: 'Electronics',
      icon: Icons.phone_android_rounded,
      bgColor: const Color(0xFFE8F6F3),
      borderColor: const Color(0xFFA2D9CE),
      contentColor: const Color(0xFF117A65),
      subCategories: [
        SubCategoryItem(title: 'Mobile Repair Shop'),
        SubCategoryItem(title: 'Appliance Service'),
        SubCategoryItem(title: 'Electronic Components'),
      ],
    ),
    MainCategoryItem(
      title: 'Fitness',
      icon: Icons.fitness_center_rounded,
      bgColor: const Color(0xFFF5EEF8),
      borderColor: const Color(0xFFD7BDE2),
      contentColor: const Color(0xFF6C3483),
      subCategories: [
        SubCategoryItem(title: 'Gym & Fitness Center'),
        SubCategoryItem(title: 'Sports Goods Store'),
        SubCategoryItem(title: 'Swimming Pool'),
      ],
    ),
    MainCategoryItem(
      title: 'Pet Care',
      icon: Icons.pets_rounded,
      bgColor: const Color(0xFFFBEEE6),
      borderColor: const Color(0xFFF5CBA7),
      contentColor: const Color(0xFFBA4A00),
      subCategories: [
        SubCategoryItem(title: 'Veterinary Clinic'),
        SubCategoryItem(title: 'Pet Food & Supplies'),
        SubCategoryItem(title: 'Pet Grooming'),
      ],
    ),
    MainCategoryItem(
      title: 'Laundry',
      icon: Icons.local_laundry_service_rounded,
      bgColor: const Color(0xFFEAF2F8),
      borderColor: const Color(0xFF85C1E9),
      contentColor: const Color(0xFF1B4F72),
      subCategories: [
        SubCategoryItem(title: 'Laundromat'),
        SubCategoryItem(title: 'Dry Cleaner'),
        SubCategoryItem(title: 'Ironing Service'),
      ],
    ),
    MainCategoryItem(
      title: 'Religious',
      icon: Icons.place_rounded,
      bgColor: const Color(0xFFF2F4F4),
      borderColor: const Color(0xFFD5DBDB),
      contentColor: const Color(0xFF2C3E50),
      subCategories: [
        SubCategoryItem(title: 'Temple / Church / Mosque'),
        SubCategoryItem(title: 'Religious Bookstore'),
      ],
    ),
    MainCategoryItem(
      title: 'Accommodation',
      icon: Icons.hotel_rounded,
      bgColor: const Color(0xFFEAECEE),
      borderColor: const Color(0xFFABB2B9),
      contentColor: const Color(0xFF566573),
      subCategories: [
        SubCategoryItem(title: 'Hotel / Resort'),
        SubCategoryItem(title: 'Guest House / Inn'),
      ],
    ),
    MainCategoryItem(
      title: 'Gardening',
      icon: Icons.local_florist_rounded,
      bgColor: const Color(0xFFE9F7EF),
      borderColor: const Color(0xFFABEBC6),
      contentColor: const Color(0xFF1E8449),
      subCategories: [
        SubCategoryItem(title: 'Plant Nursery'),
        SubCategoryItem(title: 'Garden Center & Fertilizer'),
        SubCategoryItem(title: 'Florist / Flower Shop'),
      ],
    ),
    MainCategoryItem(
      title: 'Gifts & Toys',
      icon: Icons.card_giftcard_rounded,
      bgColor: const Color(0xFFFDEDEC),
      borderColor: const Color(0xFFFADBD8),
      contentColor: const Color(0xFFB03A2E),
      subCategories: [
        SubCategoryItem(title: 'Gift & Souvenir Shop'),
        SubCategoryItem(title: 'Toy Store'),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startBannerAnimation();
  }

  void _startBannerAnimation() {
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (_pageController.hasClients) {
        int nextPage = _currentBannerIndex + 1;
        if (nextPage >= _bannerImages.length) {
          nextPage = 0;
        }
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.fastOutSlowIn,
        );
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _openSubCategoryDialog(MainCategoryItem category) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.6,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        category.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const Text(
                    'Select specific needs:',
                    style: TextStyle(fontSize: 13, color: textMuted),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: category.subCategories.length,
                      itemBuilder: (context, index) {
                        final sub = category.subCategories[index];
                        return ListTile(
                          title: Text(
                            sub.title,
                            style: const TextStyle(fontSize: 14, color: textDark),
                          ),
                          subtitle: _selectedPlaces[sub.title] == null
                              ? null
                              : Text(_selectedPlaces[sub.title]!.name),
                          trailing: Icon(
                            sub.isSelected ? Icons.check_circle : Icons.chevron_right,
                            color: accentTeal,
                          ),
                          onTap: () async {
                            await _pickPlace(sub);
                            if (context.mounted) setModalState(() {});
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentTeal,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Done',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openFullScreenNotifications() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Notifications',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 350),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const FullScreenNotificationView();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          )),
          child: child,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: primaryNavy,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Row(
                        children: [
                          Text(
                            'Good morning, Anjula!',
                            style: TextStyle(
                              color: textLight,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 4),
                          Text('👋', style: TextStyle(fontSize: 14)),
                        ],
                      ),
                      SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(Icons.location_on, color: accentTeal, size: 15),
                          SizedBox(width: 2),
                          Text(
                            'Colombo, Sri Lanka',
                            style: TextStyle(
                              color: textMuted,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.notifications_none_rounded,
                        color: textLight, size: 24),
                    onPressed: _openFullScreenNotifications,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: bgGrey,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(24),
                    topRight: Radius.circular(24),
                  ),
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: borderGrey, width: 1.2),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: accentTeal, size: 22),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                decoration: const InputDecoration(
                                  hintText: 'Search place or destination...',
                                  hintStyle: TextStyle(color: textMuted, fontSize: 13.5),
                                  border: InputBorder.none,
                                  isDense: true,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.my_location,
                                  color: primaryNavy, size: 20),
                              onPressed: () {},
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      Column(
                        children: [
                          SizedBox(
                            height: 170,
                            child: PageView.builder(
                              controller: _pageController,
                              physics: const BouncingScrollPhysics(),
                              onPageChanged: (index) {
                                setState(() {
                                  _currentBannerIndex = index;
                                });
                              },
                              itemCount: _bannerImages.length,
                              itemBuilder: (context, index) {
                                return Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.symmetric(horizontal: 2),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.05),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20),
                                    child: Image.asset(
                                      _bannerImages[index],
                                      fit: BoxFit.cover,
                                      alignment: Alignment.center,
                                      errorBuilder: (context, error, stackTrace) =>
                                          Container(
                                        color: tealSoft,
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.image_not_supported_outlined,
                                          color: accentTeal,
                                          size: 36,
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              _bannerImages.length,
                              (index) => AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                height: 6,
                                width: _currentBannerIndex == index ? 20 : 6,
                                decoration: BoxDecoration(
                                  color: _currentBannerIndex == index
                                      ? accentTeal
                                      : borderGrey,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Choose Your Needs',
                        style: TextStyle(
                          color: textDark,
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 100,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: _mainCategories.length,
                          itemBuilder: (context, index) {
                            final cat = _mainCategories[index];
                            return GestureDetector(
                              onTap: () => _openSubCategoryDialog(cat),
                              child: Container(
                                width: 80,
                                margin: const EdgeInsets.only(right: 12),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.start,
                                  children: [
                                    Container(
                                      height: 65,
                                      width: 65,
                                      decoration: BoxDecoration(
                                        color: cat.bgColor,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                            color: cat.borderColor, width: 1),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black
                                                .withValues(alpha: 0.03),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Icon(cat.icon,
                                          color: cat.contentColor, size: 28),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      cat.title,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: textDark,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      if (_selectedSubCategories.isNotEmpty) ...[
                        const Text(
                          'Selected Trip Stops:',
                          style: TextStyle(
                              color: textDark,
                              fontSize: 14,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _selectedSubCategories.map((sub) {
                            return Chip(
                              label: Text(sub, style: const TextStyle(fontSize: 12)),
                              backgroundColor: tealSoft,
                              deleteIcon: const Icon(Icons.close, size: 16),
                              onDeleted: () {
                                setState(() {
                                  _selectedSubCategories.remove(sub);
                                  _selectedPlaces.remove(sub);
                                  for (var cat in _mainCategories) {
                                    for (var s in cat.subCategories) {
                                      if (s.title == sub) s.isSelected = false;
                                    }
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                      ],
                      const Divider(color: borderGrey, thickness: 1),
                      const SizedBox(height: 14),
                      const Text(
                        'Choose your travel mode',
                        style: TextStyle(
                            color: textDark,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTravelModeCard(
                              title: 'Car',
                              icon: Icons.directions_car_filled_rounded,
                              isSelected: _selectedVehicle == 'Car',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTravelModeCard(
                              title: 'Bike',
                              icon: Icons.two_wheeler_rounded,
                              isSelected: _selectedVehicle == 'Bike',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTravelModeCard(
                              title: 'Walk',
                              icon: Icons.directions_walk_rounded,
                              isSelected: _selectedVehicle == 'Walk',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: () {
                            if (_selectedSubCategories.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Please select at least one stop!'),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                              return;
                            }
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => WaypointsScreen(
                                  selectedStops: List.of(_selectedSubCategories),
                                  selectedPlaces: Map.of(_selectedPlaces),
                                  travelMode: _selectedVehicle,
                                  initialDestination:
                                      _searchController.text.trim(),
                                ),
                              ),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: accentTeal,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Text(
                                'Proceed to Waypoints',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700),
                              ),
                              SizedBox(width: 8),
                              Icon(Icons.arrow_forward,
                                  color: Colors.white, size: 20),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTravelModeCard({
    required String title,
    required IconData icon,
    required bool isSelected,
  }) {
    return GestureDetector(
      onTap: () => setState(() => _selectedVehicle = title),
      child: Container(
        height: 50,
        decoration: BoxDecoration(
          color: isSelected ? tealSoft : bgGrey,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? accentTeal : borderGrey,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: isSelected ? accentTeal : textMuted, size: 22),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? textDark : textMuted,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FullScreenNotificationView extends StatelessWidget {
  const FullScreenNotificationView({super.key});

  static const Color accentTeal = Color(0xFF0F7F86);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color bgGrey = Color(0xFFF8FAFC);
  static const Color borderGrey = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bgGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded, color: textDark, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Notifications',
          style: TextStyle(
            color: textDark,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: borderGrey, height: 1),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildNotificationCard(
            title: 'Route Optimized Successfully!',
            time: '10 mins ago',
            description:
                'Your multi-stop route for today has been successfully planned and optimized.',
          ),
          _buildNotificationCard(
            title: 'Traffic Update in Colombo',
            time: '1 hour ago',
            description:
                'Heavy traffic reported along Galle Road near Bambalapitiya. Consider alternative lanes.',
          ),
          _buildNotificationCard(
            title: 'Welcome to Needap!',
            time: 'Yesterday',
            description:
                'Thank you for joining. Start planning your smart trips and save your time.',
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard({
    required String title,
    required String time,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderGrey, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: accentTeal,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      color: textDark,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text(
                time,
                style: const TextStyle(
                  color: textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Text(
              description,
              style: const TextStyle(
                color: textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}