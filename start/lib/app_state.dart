import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart'
    hide EmailAuthProvider, PhoneAuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_ui_auth/firebase_ui_auth.dart';
import 'package:firebase_ui_oauth_google/firebase_ui_oauth_google.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'home.dart'; // To allow usage of the Recipe and Ingredient class



class CartItem {
  final String id;
  final Recipe recipe;
  final int quantity;

  CartItem({
    required this.id,
    required this.recipe,
    required this.quantity,
  });
}

class ApplicationState extends ChangeNotifier {
  ApplicationState() {
    init();
  }

  bool _loggedIn = false;
  bool get loggedIn => _loggedIn;

  bool _isLoadingRecipes = true;
  bool get isLoadingRecipes => _isLoadingRecipes;

  // Favorites - a set of recipe titles the user has marked as favorite
  final Set<String> _favorites = {};
  bool isFavorite(String recipeTitle) => _favorites.contains(recipeTitle);

  void toggleFavorite(String recipeTitle) {
    if (_favorites.contains(recipeTitle)) {
      _favorites.remove(recipeTitle);
    } else {
      _favorites.add(recipeTitle);
    }
    notifyListeners();
  }

  List<Recipe> _recipes = [];
  List<Recipe> get recipes => _recipes;

  List<CartItem> _cart = [];
  List<CartItem> get cart => _cart;

  StreamSubscription<QuerySnapshot>? _recipesSubscription;
  StreamSubscription<QuerySnapshot>? _cartSubscription;

  Future<void> init() async {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);

    FirebaseUIAuth.configureProviders([
      EmailAuthProvider(),
      GoogleProvider(clientId: '493413081158-ehj4fla01ncnjckucsl7n14lcnvfm83p.apps.googleusercontent.com'),
    ]);

    // Fetch recipes from database immediately (accessible even to logged-out users)
    _recipesSubscription = FirebaseFirestore.instance
        .collection('recipes')
        .snapshots()
        .listen((snapshot) {
      _recipes = [];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        _recipes.add(Recipe(
          title: data['title'] ?? '',
          image: data['image'] ?? 'assets/placeholder.jpg',
          description: data['description'] ?? '',
          review: data['review'] ?? '0 Reviews',
          prep: data['prep'] ?? 'N/A',
          cook: data['cook'] ?? 'N/A',
          feeds: data['feeds'] ?? 'N/A',
          isVegetarian: data['isVegetarian'] ?? false,
          ingredients: (data['ingredients'] as List<dynamic>?)?.map((i) {
            final ingredientMap = i as Map<String, dynamic>;
            return Ingredient(
              name: ingredientMap['name'] ?? '',
              baseQuantity: (ingredientMap['baseQuantity'] ?? 0).toDouble(),
              unit: ingredientMap['unit'] ?? '',
            );
          }).toList() ?? [],
        ));
      }
      _isLoadingRecipes = false;
      notifyListeners();
    }, onError: (error) {
      debugPrint('Error fetching recipes: $error');
      _isLoadingRecipes = false;
      notifyListeners();
    });

    FirebaseAuth.instance.userChanges().listen((user) {
      if (user != null) {
        _loggedIn = true;

        // 3. Sync Cart item updates from database live whenever user logs in
        _cartSubscription = FirebaseFirestore.instance
            .collection('carts')
            .where('userId', isEqualTo: user.uid)
            .snapshots()
            .listen((snapshot) {
          _cart = [];
          for (final doc in snapshot.docs) {
            final data = doc.data();
            final recipe = Recipe(
              title: data['title'] ?? '',
              image: data['image'] ?? 'assets/placeholder.jpg',
              description: data['description'] ?? '',
              review: data['review'] ?? '',
              prep: data['prep'] ?? '',
              cook: data['cook'] ?? '',
              feeds: data['feeds'] ?? '',
              isVegetarian: data['isVegetarian'] ?? false,
              ingredients: (data['ingredients'] as List<dynamic>?)?.map((i) {
                final ingredientMap = i as Map<String, dynamic>;
                return Ingredient(
                  name: ingredientMap['name'] ?? '',
                  baseQuantity: (ingredientMap['baseQuantity'] ?? 0).toDouble(),
                  unit: ingredientMap['unit'] ?? '',
                );
              }).toList() ?? [],
            );
            
            _cart.add(CartItem(
              id: doc.id,
              recipe: recipe,
              quantity: data['quantity'] ?? 1,
            ));
          }
          notifyListeners();
        });

      } else {
        _loggedIn = false;
        _cart = [];
        _cartSubscription?.cancel();
      }
      notifyListeners();
    });
  }

  // 4. Database actions to add a recipe item directly to the user's cart collection
  Future<void> addToFirestoreCart(Recipe recipe) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return; // User must be authenticated to write to their cart

    final querySnapshot = await FirebaseFirestore.instance
        .collection('carts')
        .where('userId', isEqualTo: user.uid)
        .where('title', isEqualTo: recipe.title)
        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      // Item exists, increment quantity
      final docId = querySnapshot.docs.first.id;
      final currentQuantity = querySnapshot.docs.first.data()['quantity'] ?? 1;
      await FirebaseFirestore.instance.collection('carts').doc(docId).update({
        'quantity': currentQuantity + 1,
      });
    } else {
      // Item doesn't exist, add it
      await FirebaseFirestore.instance.collection('carts').add({
        'userId': user.uid,
        'title': recipe.title,
        'image': recipe.image,
        'description': recipe.description,
        'review': recipe.review,
        'prep': recipe.prep,
        'cook': recipe.cook,
        'feeds': recipe.feeds,
        'isVegetarian': recipe.isVegetarian,
        'quantity': 1,
        'ingredients': recipe.ingredients.map((i) => {
          'name': i.name,
          'baseQuantity': i.baseQuantity,
          'unit': i.unit,
        }).toList(),
        'timestamp': FieldValue.serverTimestamp(),
      });
    }
  }

  // 5. Database action to remove an item from the cart completely
  Future<void> removeFromFirestoreCart(String docId) async {
    await FirebaseFirestore.instance.collection('carts').doc(docId).delete();
  }

  @override
  void dispose() {
    _recipesSubscription?.cancel();
    _cartSubscription?.cancel();
    super.dispose();
  }
}