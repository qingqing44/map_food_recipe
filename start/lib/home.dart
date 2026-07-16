import 'dart:convert'; // For jsonDecode
import 'dart:io'; // 👈 Add this import
import 'package:easy_stars/easy_stars.dart';
import 'package:firebase_auth/firebase_auth.dart' hide EmailAuthProvider, PhoneAuthProvider; 
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:flutter/material.dart';    
import 'package:go_router/go_router.dart'; // Needed for navigation paths
import 'package:http/http.dart' as http; // For network requests
import 'package:provider/provider.dart';

import 'app_state.dart';                         

class Ingredient {
  const Ingredient({
    required this.name,
    required this.baseQuantity,
    required this.unit,
  });
  final String name;
  final double baseQuantity;
  final String unit;
}

class Recipe {
  const Recipe({
    required this.title,
    required this.image,
    required this.description,
    required this.review,
    required this.prep,
    required this.cook,
    required this.feeds,
    this.ingredients = const [],
    this.isVegetarian = false,
  });

  final String title;
  final String image;
  final String description;
  final String review;
  final String prep;
  final String cook;
  final String feeds;
  final List<Ingredient> ingredients;
  final bool isVegetarian;
}

class RecipeViewModel extends ChangeNotifier {
  RecipeViewModel(this.recipe, this._appState);
  final Recipe recipe;
  final ApplicationState _appState;

  bool get isFavorite => _appState.isFavorite(recipe.title);

  void toggleFavorite() {
    _appState.toggleFavorite(recipe.title);
    notifyListeners();
  }

  int _servingSize = 1;
  int get servingSize => _servingSize;

  void incrementServings() {
    _servingSize++;
    notifyListeners();
  }

  void decrementServings() {
    if (_servingSize > 1) {
      _servingSize--;
      notifyListeners();
    }
  }

  List<Ingredient> get currentIngredients {
    return recipe.ingredients.map((i) => Ingredient(
      name: i.name,
      baseQuantity: i.baseQuantity * _servingSize,
      unit: i.unit,
    )).toList();
  }
}

class RecipeListViewModel extends ChangeNotifier {
  RecipeListViewModel(this._allRecipes);
  List<RecipeViewModel> _allRecipes;

  bool _showVegetarianOnly = false;
  bool get showVegetarianOnly => _showVegetarianOnly;

  void toggleVegetarianFilter(bool value) {
    _showVegetarianOnly = value;
    notifyListeners();
  }

  void updateRecipes(List<RecipeViewModel> recipes) {
    _allRecipes = recipes;
    notifyListeners();
  }

  List<RecipeViewModel> get displayedRecipes {
    if (_showVegetarianOnly) {
      return _allRecipes.where((r) => r.recipe.isVegetarian).toList();
    }
    return _allRecipes;
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

// 1. Added SingleTickerProviderStateMixin to handle custom tab animations
class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late Future<Album> futureAlbum;
  late TabController _tabController; // 2. Declared custom TabController

  RecipeViewModel? selectedRecipe;
  RecipeListViewModel? recipeListVM;

  @override
  void initState() {
    super.initState();
    futureAlbum = fetchAlbum(); 
    
    // 3. Initialized the TabController with 3 tabs
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose(); // 4. Dispose it properly to avoid leaks
    recipeListVM?.dispose();
    super.dispose();
  }

  void _showRecipeDetails(RecipeViewModel recipeVM, BuildContext context) {
    setState(() {
      selectedRecipe = recipeVM;
    });
    
    // Redirects to index 1 (the Recipes tab)
    _tabController.animateTo(1); 
  }

  void _addToCart(Recipe item) {
    final appState = Provider.of<ApplicationState>(context, listen: false);
    if (!appState.loggedIn) {
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Please sign in to add to cart')));
      return;
    }
    
    appState.addToFirestoreCart(item);
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('${item.title} added to cart')));
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<ApplicationState>(context);
    
    if (appState.isLoadingRecipes) {
      return const Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(40.0),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    if (appState.recipes.isNotEmpty) {
      if (recipeListVM == null) {
        recipeListVM = RecipeListViewModel(
          appState.recipes.map((r) => RecipeViewModel(r, appState)).toList(),
        );
        selectedRecipe = recipeListVM!.displayedRecipes.first;
      } else if (recipeListVM!._allRecipes.length != appState.recipes.length) {
        recipeListVM!.updateRecipes(
          appState.recipes.map((r) => RecipeViewModel(r, appState)).toList()
        );
        if (selectedRecipe == null && recipeListVM!.displayedRecipes.isNotEmpty) {
          selectedRecipe = recipeListVM!.displayedRecipes.first;
        }
      }
    }
    // 5. Replaced DefaultTabController completely with standard Scaffold
    // passing our explicit custom controller down to TabBar and TabBarView
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe & Meetup App'),
        actions: [
          Consumer<ApplicationState>(
            builder: (context, appState, _) {
              if (appState.loggedIn) {
                return Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.person),
                      tooltip: 'User Profile',
                      onPressed: () {
                        context.push('/profile');
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.logout),
                      tooltip: 'Sign out',
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                        if (context.mounted) {
                          context.go('/sign-in');
                        }
                      },
                    ),
                  ],
                );
              } else {
                return TextButton.icon(
                  icon: const Icon(Icons.login, color: Colors.white),
                  label: const Text('Sign In', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(
                    backgroundColor: const Color(0xFF9575CD), // Soft Lavender
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: () {
                    context.go('/sign-in');
                  },
                );
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController, // 6. Linked custom controller to TabBar
          indicatorColor: Colors.white,
          indicatorWeight: 4,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.home_rounded), text: 'Home'),
            Tab(icon: Icon(Icons.menu_book_rounded), text: 'Recipes'),
            Tab(icon: Icon(Icons.shopping_cart_rounded), text: 'Cart'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController, // 7. Linked custom controller to TabBarView
        children: [
          // Home tab content
          SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FutureBuilder<Album>(
                  future: futureAlbum,
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (selectedRecipe == null || recipeListVM == null)
                            const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("No recipes found in the database.")))
                          else ...[
                            FavouriteSection(
                              image: selectedRecipe!.recipe.image,
                            ),
                            const SizedBox(height: 12),
                            ListenableBuilder(
                              listenable: recipeListVM!,
                              builder: (context, _) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 12.0),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text('Show Only Vegetarian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                          Switch(
                                            value: recipeListVM!.showVegetarianOnly,
                                            onChanged: (val) => recipeListVM!.toggleVegetarianFilter(val),
                                            activeColor: const Color(0xFF9575CD),
                                          ),
                                        ],
                                      ),
                                    ),
                                    SizedBox(
                                      height: 200,
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        child: Row(
                                          children: recipeListVM!.displayedRecipes.map((rVM) {
                                            return Padding(
                                              padding: const EdgeInsets.only(right: 12),
                                              child: ListenableBuilder(
                                                listenable: appState,
                                                builder: (context, _) => _CategoryCard(
                                                  recipeVM: rVM,
                                                  onTap: () => _showRecipeDetails(rVM, context),
                                                ),
                                              ),
                                            );
                                          }).toList(),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ],
                          ],
                        );
                      } else if (snapshot.hasError) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.red)),
                          ),
                        );
                      }

                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(40.0),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),

            // Recipes tab content
            SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (selectedRecipe == null)
                    const Center(child: Padding(padding: EdgeInsets.all(40), child: Text("No recipes found! Please add them to your database.")))
                  else
                    ListenableBuilder(
                      listenable: selectedRecipe!,
                      builder: (context, _) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: DescriptionSection(
                                recipeVM: selectedRecipe!,
                                onAddToCart: () => _addToCart(selectedRecipe!.recipe),
                              ),
                            ),
                            Expanded(
                              flex: 7,
                              child: Stack(
                                children: [
                                  FavouriteSection(
                                    image: selectedRecipe!.recipe.image,
                                  ),
                                  Positioned(
                                    top: 16,
                                    right: 16,
                                    child: IconButton(
                                      icon: Icon(
                                        selectedRecipe!.isFavorite ? Icons.favorite : Icons.favorite_border,
                                        color: selectedRecipe!.isFavorite ? Colors.red : Colors.white,
                                        size: 40,
                                      ),
                                      onPressed: () {
                                        selectedRecipe!.toggleFavorite();
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                ],
              ),
            ),

            // Cart tab content
            appState.cart.isEmpty
                ? const Center(
                    child: Text(
                      'Your cart is empty.',
                      style: TextStyle(fontSize: 18),
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.all(10),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final itemWidth = (constraints.maxWidth - 20) / 3;
                        return SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: appState.cart.map((cartItem) {
                              final recipe = cartItem.recipe;
                              return SizedBox(
                                width: itemWidth,
                                child: Card(
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      14,
                                    ),
                                  ),
                                  elevation: 2,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Stack(
                                        children: [
                                          ClipRRect(
                                            borderRadius: const BorderRadius.only(
                                              topLeft: Radius.circular(14),
                                              topRight: Radius.circular(14),
                                            ),
                                            child: SizedBox(
                                              height: 550,
                                              width: double.infinity,
                                              child: Image.asset(
                                                recipe.image,
                                                fit: BoxFit.cover,
                                              ),
                                            ),
                                          ),
                                          Positioned(
                                            top: 8,
                                            right: 8,
                                            child: Material(
                                              color: Colors.white.withOpacity(0.8),
                                              shape: const CircleBorder(),
                                              child: IconButton(
                                                icon: const Icon(Icons.delete, color: Colors.red),
                                                onPressed: () {
                                                  appState.removeFromFirestoreCart(cartItem.id);
                                                  ScaffoldMessenger.of(context)
                                                    ..removeCurrentSnackBar()
                                                    ..showSnackBar(SnackBar(content: Text('${recipe.title} removed from cart')));
                                                },
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 8,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              recipe.title,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${cartItem.quantity} item${cartItem.quantity > 1 ? 's' : ''}',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                color: Colors.black54,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        );
                      },
                    ),
                  ),
          ],
        ),
    );
  }
}

// Rest of your file (DescriptionSection, FavouriteSection, _CategoryCard, Album, fetchAlbum) remains exactly the same...
class DescriptionSection extends StatelessWidget {
  const DescriptionSection({
    super.key,
    required this.recipeVM,
    this.onAddToCart,
  });

  final RecipeViewModel recipeVM;
  final VoidCallback? onAddToCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildInfoBox(Text(recipeVM.recipe.title, style: const TextStyle(fontSize: 16))),
          const SizedBox(height: 20),
          _buildInfoBox(
            Text(recipeVM.recipe.description, softWrap: true, style: const TextStyle(fontSize: 15)),
          ),
          const SizedBox(height: 16),
          _buildInfoBox(
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                EasyStarsDisplay(
                  initialRating: 5,
                  readOnly: true,
                  filledColor: Colors.black,
                ),
                const SizedBox(width: 40),
                Text(recipeVM.recipe.review, style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildInfoBox(
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildIconColumn(Icons.kitchen_outlined, 'PREP:', recipeVM.recipe.prep),
                _buildIconColumn(Icons.timer, 'COOK:', recipeVM.recipe.cook),
                _buildIconColumn(Icons.restaurant_outlined, 'FEEDS:', recipeVM.recipe.feeds),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _buildInfoBox(
            Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Serving Size:', style: TextStyle(fontWeight: FontWeight.bold)),
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: recipeVM.servingSize > 1 ? recipeVM.decrementServings : null,
                        ),
                        Text('${recipeVM.servingSize}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: recipeVM.incrementServings,
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(),
                ...recipeVM.currentIngredients.map((i) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(i.name),
                      Text('${i.baseQuantity} ${i.unit}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                )),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (onAddToCart != null) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ElevatedButton.icon(
                onPressed: onAddToCart,
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Add to cart'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoBox(Widget child) {
    return Container(
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFD1C4E9).withOpacity(0.4), // Soft lavender shadow
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
        border: Border.all(color: const Color(0xFFEDE7F6), width: 2), // Very soft purple border
      ),
      child: child,
    );
  }

  Widget _buildIconColumn(IconData icon, String label, String time) {
    return Column(
      children: [
        Icon(icon, color: const Color.fromARGB(255, 94, 197, 97)),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        Text(time, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}

class FavouriteSection extends StatelessWidget {
  const FavouriteSection({super.key, required this.image});

  final String image;

  @override
  Widget build(BuildContext context) {
    return Image.asset(image, height: 500, fit: BoxFit.cover);
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({required this.recipeVM, this.onTap});

  final RecipeViewModel recipeVM;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      height: 100,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: onTap,
          child: Stack(
            children: [
              Positioned.fill(child: Image.asset(recipeVM.recipe.image, fit: BoxFit.cover)),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF7E57C2).withOpacity(0.85), Colors.transparent],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ),
              Positioned(
                left: 8,
                bottom: 8,
                right: 8,
                child: Row(
                  children: [
                    const Icon(Icons.local_dining, color: Colors.white, size: 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        recipeVM.recipe.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          shadows: [Shadow(color: Colors.black87, blurRadius: 4)],
                        ),
                      ),
                    ),
                    // Heart icon synced with detail page
                    GestureDetector(
                      onTap: () => recipeVM.toggleFavorite(),
                      child: Icon(
                        recipeVM.isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: recipeVM.isFavorite ? Colors.red : Colors.white,
                        size: 18,
                        shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class Album {
  final int userId;
  final int id;
  final String title;

  const Album({required this.userId, required this.id, required this.title});

  factory Album.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'userId': int userId, 'id': int id, 'title': String title} => Album(
        userId: userId,
        id: id,
        title: title,
      ),
      _ => throw const FormatException('Failed to load album.'),
    };
  }
}

Future<Album> fetchAlbum() async {
  final response = await http.get(
    Uri.parse('https://jsonplaceholder.typicode.com/albums/1'),
    headers: {'Accept': 'application/json'},
  );

  if (response.statusCode == 200) {
    return Album.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  } else {
    throw Exception('Failed to load album');
  }
}