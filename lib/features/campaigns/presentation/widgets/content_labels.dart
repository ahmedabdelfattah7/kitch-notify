import 'package:material_ui/material_ui.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/failure_message.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/content_item.dart';
import '../../domain/entities/tap_target.dart';

/// Labels and icons for the "When tapped, open" picker.
extension TapTargetLabels on AppLocalizations {
  String destinationLabel(TapDestination destination) => switch (destination) {
    TapDestination.home => destinationHome,
    TapDestination.recipe => destinationRecipe,
    TapDestination.category => destinationCategory,
    TapDestination.chef => destinationChef,
    TapDestination.brand => destinationBrand,
    TapDestination.favourites => destinationFavourites,
  };

  String specificLabel(ContentKind kind) => switch (kind) {
    ContentKind.recipe => specificRecipe,
    ContentKind.category => specificCategory,
    ContentKind.chef => specificChef,
    ContentKind.brand => specificBrand,
  };

  String allLabel(ContentKind kind) => switch (kind) {
    ContentKind.recipe => allRecipes,
    ContentKind.category => allCategories,
    ContentKind.chef => allChefs,
    ContentKind.brand => allBrands,
  };

  String allHelp(ContentKind kind) => switch (kind) {
    ContentKind.recipe => allRecipesHelp,
    ContentKind.category => allCategoriesHelp,
    ContentKind.chef => allChefsHelp,
    ContentKind.brand => allBrandsHelp,
  };

  String searchHint(ContentKind kind) => switch (kind) {
    ContentKind.recipe => searchRecipes,
    ContentKind.category => searchCategories,
    ContentKind.chef => searchChefs,
    ContentKind.brand => searchBrands,
  };

  String taxonomyLabel(CategoryTaxonomy taxonomy) => switch (taxonomy) {
    CategoryTaxonomy.occasion => taxonomyOccasion,
    CategoryTaxonomy.course => taxonomyCourse,
    CategoryTaxonomy.cuisine => taxonomyCuisine,
    CategoryTaxonomy.dietary => taxonomyDietary,
    CategoryTaxonomy.cookingMethod => taxonomyCookingMethod,
  };

  String languageName(ContentLanguage language) =>
      language == ContentLanguage.en ? languageEnglish : languageArabic;

  /// Content lookups have their own API codes; anything else is generic.
  String contentFailure(Failure failure) => switch (failure.code) {
    'kitch_login_missing' => kitchLoginMissing,
    'kitch_login_rejected' => kitchLoginRejected,
    'content_not_found' => contentNotFound,
    'upstream' => contentUnavailable,
    _ => failure.message(this),
  };
}

IconData destinationIcon(TapDestination destination) => switch (destination) {
  TapDestination.home => Icons.home_outlined,
  TapDestination.recipe => Icons.restaurant_menu,
  TapDestination.category => Icons.category_outlined,
  TapDestination.chef => Icons.soup_kitchen_outlined,
  TapDestination.brand => Icons.storefront_outlined,
  TapDestination.favourites => Icons.favorite_border,
};

IconData contentIcon(ContentKind kind) => destinationIcon(switch (kind) {
  ContentKind.recipe => TapDestination.recipe,
  ContentKind.category => TapDestination.category,
  ContentKind.chef => TapDestination.chef,
  ContentKind.brand => TapDestination.brand,
});
