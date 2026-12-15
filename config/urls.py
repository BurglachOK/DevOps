from django.http import HttpResponse
from django.urls import path


def home(request):
    return HttpResponse("Django + PostgreSQL + Nginx works!")


urlpatterns = [
    path("", home),
]