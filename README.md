# EteraPlast Internship App

Програмний продукт для ведення обліку пластикових меблевих компонентів. Застосунок створений у рамках виробничої практики з використанням **Flutter** та **SQLite**, працює на **Windows** та **Android**.

## Функціонал
- Ведення довідника компонентів, категорій і підкатегорій  
- Пошук, фільтрація та автодоповнення для зручного введення  
- Формування та експорт звітів  
- Повністю автономна робота без підключення до мережі  
- Стабільна робота як на настільних ПК, так і на мобільних пристроях  

## Технологічний стек
- **Flutter 3.32.8 (stable)**  
- **Dart 3.8.1**  
- **SQLite** для локального зберігання даних  

## Вимоги
Перед початком переконайтеся, що встановлено:  
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (версія 3.32 або новіша)  
- [Android Studio](https://developer.android.com/studio) з Flutter-плагіном  

## Розгортання проєкту

1. Клонуйте репозиторій:
   ```bash
   git clone https://github.com/Misha17056/EteraPlast_intership.git
   cd EteraPlast_intership
3. Встановіть залежності:
   ```bash
   flutter pub get
5. (За потреби) Прийміть ліцензії Android SDK:
   ```bash
   flutter doctor --android-licenses
7. Переконайтеся, що немає помилок:
   ```bash
   flutter doctor
9. Запуск на Windows:
    ```bash
   flutter run -d windows
11. Запуск на Android:
    ```bash
    flutter run -d android
    
## Ліцензія
Проєкт створений у навчальних цілях. Використання коду за межами практики погоджуйте з автором.
