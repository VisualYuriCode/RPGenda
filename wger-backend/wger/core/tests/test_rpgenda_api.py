# Django
from django.test import SimpleTestCase
from django.urls import Resolver404, resolve


class RpgendaApiRoutesTestCase(SimpleTestCase):
    def test_removed_content_is_not_routed(self):
        for route in (
            'ingredient',
            'ingredientinfo',
            'ingredient-sync',
            'ingredientweightunit',
            'ingredient-image',
            'nutritionplan',
            'nutritionplaninfo',
            'nutritiondiary',
            'meal',
            'mealitem',
            'gallery',
        ):
            with self.subTest(route=route), self.assertRaises(Resolver404):
                resolve(f'/api/v2/{route}/')

    def test_retained_routes(self):
        for route in (
            'exercise-submission/',
            'routine/',
            'exerciseinfo/',
            'workoutsession/',
            'workoutlog/',
            'measurement/',
            'measurement-category/',
            'trophy/',
            'powersync-token',
            'upload-powersync-data',
        ):
            with self.subTest(route=route):
                resolve(f'/api/v2/{route}')
