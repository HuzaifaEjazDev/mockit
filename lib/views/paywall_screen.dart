import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'home_screen.dart';

class PaywallScreen extends StatefulWidget {
  final bool fromRatingScreen; // New parameter to indicate navigation source
  
  const PaywallScreen({super.key, this.fromRatingScreen = false});

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> with SingleTickerProviderStateMixin {
  int _selectedPlanIndex = 0;
  late AnimationController _animationController;
  late Animation<Offset> _animation;
  
  // Static network images for the carousel
  final List<String> _carouselImages = [
    'https://picsum.photos/400/300?random=1',
    'https://picsum.photos/400/300?random=2',
    'https://picsum.photos/400/300?random=3',
    'https://picsum.photos/400/300?random=4',
    'https://picsum.photos/400/300?random=5',
  ];

  final List<Map<String, dynamic>> _subscriptionPlans = [
    {
      'name': 'Weekly',
      'price': '\$4.99',
      'period': 'week',
      'description': 'Billed weekly'
    },
    {
      'name': 'Yearly',
      'price': '\$29.99',
      'period': 'year',
      'description': 'Billed yearly'
    },
  ];

  @override
  void initState() {
    super.initState();
    // Initialize animation controller for continuous scrolling
    _animationController = AnimationController(
      duration: const Duration(seconds: 20),
      vsync: this,
    );
    
    _animation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-1.0, 0.0),
    ).animate(_animationController);
    
    // Repeat the animation infinitely
    _animationController.repeat();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/bg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Header without back/close button
              const SizedBox(height: 16),
              
              // Main content
              Expanded(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title with cross icon in the same row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Upgrade to Pro',
                              style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () {
                                if (widget.fromRatingScreen) {
                                  // Navigate to home screen when coming from rating screen
                                  Navigator.pushAndRemoveUntil(
                                    context,
                                    MaterialPageRoute(builder: (context) => const HomeScreen()),
                                    (route) => false,
                                  );
                                } else {
                                  // Default behavior - just pop the current screen
                                  Navigator.pop(context);
                                }
                              },
                              iconSize: 24,
                            ),
                          ],
                        ),
                        
                        // Subtitle
                        Text(
                          'Unlimited access to all premium assets & features.',
                          textAlign: TextAlign.left,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            fontWeight: FontWeight.w300,
                            color: Colors.white,
                          ),
                        ),
                        
                        const SizedBox(height: 40),
                        
                        // Continuous horizontal scrolling carousel
                        _buildContinuousImageCarousel(),
                        
                        const SizedBox(height: 48),
                        
                        // Subscription Plans
                        _buildPlanSelector(),
                        
                        const SizedBox(height: 40),
                        
                        // Subscribe Button
                        _buildSubscribeButton(),
                        
                        const SizedBox(height:12),
                        
                        Center(
                          child: TextButton(
                            onPressed: (){}, 
                            child: Text('Manage Subscription', style: TextStyle(color: Colors.white),)
                           ),
                        )
                        
                        // // Features List
                        // _buildFeaturesList(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContinuousImageCarousel() {
    return SizedBox(
      height: 200,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: OverflowBox(
          maxWidth: double.infinity,
          child: AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(
                  // Calculate the offset to create continuous scrolling
                  _animation.value.dx * 1000,
                  0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Repeat images multiple times to create seamless loop
                    ...List.generate(_carouselImages.length * 3, (index) {
                      final imageIndex = index % _carouselImages.length;
                      return Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            width: 200,
                            height: 200,
                            child: CachedNetworkImage(
                              imageUrl: _carouselImages[imageIndex],
                              fit: BoxFit.cover,
                              placeholder: (context, url) => Container(
                                color: Colors.grey[300],
                                child: const Center(
                                  child: CircularProgressIndicator(),
                                ),
                              ),
                              errorWidget: (context, url, error) => Container(
                                color: Colors.grey[300],
                                child: const Icon(Icons.error),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildPlanSelector() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        children: List.generate(_subscriptionPlans.length, (index) {
          final plan = _subscriptionPlans[index];
          final isSelected = _selectedPlanIndex == index;
          
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedPlanIndex = index;
              });
            },
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected 
                    ? Colors.white.withValues(alpha: 0.2) 
                    : Colors.transparent,
                borderRadius: index == 0 
                    ? const BorderRadius.vertical(top: Radius.circular(16))
                    : index == _subscriptionPlans.length - 1
                        ? const BorderRadius.vertical(bottom: Radius.circular(16))
                        : null,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            plan['name'],
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.white,
                            ),
                          ),
                          // Add Save 50% button next to Yearly plan
                          if (plan['name'] == 'Yearly')
                            Container(
                              margin: const EdgeInsets.only(left: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.yellow, // Yellow background
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Save 50%',
                                style: GoogleFonts.poppins(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        plan['description'],
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    plan['price'],
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSubscribeButton() {
    final selectedPlan = _subscriptionPlans[_selectedPlanIndex];
    
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(16),
      ),
      child: TextButton(
        onPressed: () {
          // Handle subscription purchase
          _handleSubscriptionPurchase();
        },
        child: Text(
          'Subscribe to ${selectedPlan['name']} Plan',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w500,
            color: Colors.black,
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturesList() {
    final features = [
      'Unlimited mockup creations',
      'Access to all premium templates',
      'High-resolution exports',
      'Priority customer support',
      'Ad-free experience',
    ];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Premium Features',
          style: GoogleFonts.poppins(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        ...features.map((feature) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: Row(
              children: [
                Icon(
                  Icons.check_circle,
                  color: Colors.green[400],
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    feature,
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ],
    );
  }

  void _handleSubscriptionPurchase() {
    // In a real implementation, this would connect to a payment service
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Subscription feature would be implemented with a payment service',
          style: GoogleFonts.poppins(),
        ),
        backgroundColor: Colors.green,
      ),
    );
    
    // For demo purposes, we'll just pop the screen
    Navigator.pop(context);
  }
}