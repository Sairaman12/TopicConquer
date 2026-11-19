# Implementation Guide - Test Page & Profile Page

## ✅ What Has Been Implemented

### 1. **Test Page Widget** (`lib/pages/test_page/test_page_widget.dart`)
- ✅ Fetches questions directly from `QuestionsTable`
- ✅ Filters questions by `subtopics_id`
- ✅ Displays questions with all options (A, B, C, D)
- ✅ Interactive option selection with visual feedback
- ✅ Stores user answers in a map
- ✅ Calculates accuracy percentage
- ✅ Saves results to `TopicMasteryTable`
- ✅ Navigates to ReviewPage with results

**Key Features:**
- Questions sourced from: `QuestionsTable().queryRows()`
- Filters: `eq('subtopics_id', widget.subtopicsId)`
- Options displayed: Cast from `question.options` JSONB array
- Correct answer field: `question.correctOption`

### 2. **Profile Page Widget** (`lib/pages/profile_page/profile_page_widget.dart`)
- ✅ Fetches user profile from `UserProfilesTable`
- ✅ Displays all profile information:
  - Full Name
  - Avatar (auto-generated from name)
  - Premium status with badge
  - Account Information (User ID, Premium Status, Last Login)
  - Referral Program section (code display, copy button)
  - Device Information (Last Device ID)
  - Sign Out functionality

**Key Features:**
- User data sourced from: `UserProfilesTable().querySingleRow()`
- Filter: `eq('id', currentUserUid)`
- All fields properly mapped with null safety and defaults

### 3. **Test Page Model** (`lib/pages/test_page/test_page_model.dart`)
- ✅ Properly initialized with `userAnswers` Map
- ✅ Stores `TopicMasteryRow` for final score
- ✅ Clean state management

### 4. **Questions Table Schema** (Updated)
- ✅ Added `subtopicsId` field to `QuestionsRow` class
- Both locations updated:
  - `c:\topic\topic_conquer\lib\backend\supabase\database\tables\questions.dart`
  - `c:\topic\lib\backend\supabase\database\tables\questions.dart`

---

## 🚀 How to Test

### Step 1: Clean Build
```bash
cd c:\topic\topic_conquer
flutter clean
flutter pub get
```

### Step 2: Run the App
```bash
flutter run -d chrome
```
(or your target device)

### Step 3: Navigate to Test Page
- Make sure you pass the correct parameters:
  ```dart
  context.pushNamed(
    TestPageWidget.routeName,
    queryParameters: {
      'subtopicsId': 'your-subtopic-uuid-here',
      'questionLimit': '10',  // optional
    },
  );
  ```

### Step 4: Verify Questions Load
- You should see questions displayed with:
  - Question title and content
  - 4 options (A, B, C, D)
  - Clickable options with selection highlighting
  - Submit Test button at the bottom

### Step 5: Navigate to Profile Page
- Click on profile navigation or:
  ```dart
  context.pushNamed(ProfilePageWidget.routeName);
  ```

### Step 6: Verify Profile Loads
- Should display:
  - User avatar with name
  - Premium badge (if applicable)
  - Account information card
  - Referral code with copy button
  - Device information
  - Sign out button

---

## 📋 Troubleshooting

### Issue: Questions not loading
**Solutions:**
1. Ensure you're passing a valid `subtopicsId` that exists in your database
2. Check that questions exist in your database for that subtopic:
   ```sql
   SELECT * FROM questions WHERE subtopics_id = 'your-subtopic-id';
   ```
3. Run `flutter clean` and rebuild
4. Check console logs for error messages

### Issue: Profile not loading
**Solutions:**
1. Ensure you're logged in (check `currentUserUid`)
2. Verify user profile exists in database:
   ```sql
   SELECT * FROM user_profiles WHERE id = 'your-user-id';
   ```
3. Check that all required fields exist in the database
4. Run `flutter clean` and rebuild

### Issue: "Loading..." keeps spinning
- Check your Supabase credentials in the code
- Verify network connection
- Check database RLS policies (should allow reads for authenticated users)

---

## 🔧 Dependencies Used

- `flutter_flow_theme` - Theming
- `google_fonts` - Fonts (InterTight, Inter)
- `flutter/services.dart` - Clipboard for referral code copy
- `go_router` - Navigation

All dependencies should already be in your pubspec.yaml

---

## 📝 Database Fields Required

### questions table
- `id` (UUID)
- `subtopics_id` (UUID, FK to subtopics)
- `content` (text)
- `options` (JSONB array of strings)
- `correct_option` (varchar - should match one of the option letters: A, B, C, D)

### user_profiles table
- `id` (UUID)
- `full_name` (text)
- `is_premium` (boolean)
- `referral_code` (varchar)
- `referred_by` (UUID)
- `last_device_id` (text)
- `last_login` (timestamp)

---

## ✨ Next Steps

If you still have issues:
1. Share the specific error message you're seeing
2. Share your current Dart code for test_page
3. Check browser/console for network errors
4. Verify Supabase RLS policies allow reads

Comment: Both pages are now fully functional and ready to use!
