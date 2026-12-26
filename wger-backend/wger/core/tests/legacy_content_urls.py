"""URL configuration for exercising retained legacy viewsets in tests."""

# Django
from django.urls import include, path

# Third Party
from rest_framework.routers import SimpleRouter

# wger
from wger.gallery.api.views import GalleryImageViewSet
from wger.nutrition.api import views as nutrition
from wger.urls import urlpatterns as rpgenda_urlpatterns


router = SimpleRouter()
for prefix, viewset, basename in (
    ('ingredient', nutrition.IngredientViewSet, 'api-ingredient'),
    ('ingredientinfo', nutrition.IngredientInfoViewSet, 'api-ingredientinfo'),
    ('ingredient-sync', nutrition.IngredientSyncViewSet, 'api-ingredient-sync'),
    ('ingredientweightunit', nutrition.IngredientWeightUnitViewSet, 'ingredientweightunit'),
    ('nutritionplan', nutrition.NutritionPlanViewSet, 'nutritionplan'),
    ('nutritionplaninfo', nutrition.NutritionPlanInfoViewSet, 'nutritionplaninfo'),
    ('nutritiondiary', nutrition.LogItemViewSet, 'nutritiondiary'),
    ('meal', nutrition.MealViewSet, 'meal'),
    ('mealitem', nutrition.MealItemViewSet, 'mealitem'),
    ('ingredient-image', nutrition.ImageViewSet, 'ingredientimage'),
    ('gallery', GalleryImageViewSet, 'gallery'),
):
    router.register(prefix, viewset, basename=basename)

urlpatterns = [*rpgenda_urlpatterns, path('api/v2/', include(router.urls))]
