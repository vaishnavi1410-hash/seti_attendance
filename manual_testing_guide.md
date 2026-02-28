# manual_testing_guide.md

This guide provides step-by-step instructions to verify the new features in the Student Attendance application.

## 1. Geofencing (Location-Based Attendance)
**Goal**: Verify that attendance can only be marked within the college campus.
- **Prerequisite**: Ensure location services are enabled on your device.
- **Steps**:
    1. Log in as a **Student**.
    2. Navigate to your **Batch** and tap **Mark Attendance**.
    3. If you are **Outside** the campus radius (200m from Shriyash Institute, Miraj):
        - You should see a "Verifying Location..." message.
        - The "MARK IN" button should be disabled with a message "Outside Campus Area".
    4. If you are **Inside** the campus:
        - The "MARK IN" button should be enabled.
- **Expected Result**: Attendance is restricted based on physical proximity to the campus.

## 2. Teacher Analytics & PDF Export
**Goal**: Verify that teachers can see attendance summaries and export PDF reports.
- **Steps**:
    1. Log in as a **Teacher**.
    2. Open any **Batch**.
    3. **Analytics**: Verify the "Present" and "Absent" counts at the top match the list below.
    4. **PDF Export**:
        - Tap the **PDF icon** in the top-right corner.
        - Verify a PDF preview opens with a table containing Roll Number, Student Name, In Time, and Out Time.
- **Expected Result**: Data is accurate and professional PDF reports are generated.

## 3. Dynamic Holiday Calendar & Notifications
**Goal**: Verify admins can add holidays and students receive alerts.
- **Steps**:
    1. Log in as a **Teacher** (Admin role).
    2. Tap **ADD NEW HOLIDAY (NOTIFY STUDENTS)** on the dashboard.
    3. Fill in the title (e.g., "Maha Shivratri"), pick a date, and tap **PUBLISH**.
    4. Log in as a **Student**.
    5. You should receive a **Local Notification** saying "New Holiday: Maha Shivratri".
    6. Tap **VIEW ACADEMIC CALENDAR** to see the new entry highlighted or listed.
- **Expected Result**: The holiday is synchronized across users, and students are alerted.

## 4. Roll Number Tracking
**Goal**: Ensure roll numbers are captured and displayed correctly.
- **Steps**:
    1. Mark attendance for a student.
    2. Verify the roll number appears in the Teacher's list and in the exported PDF.
- **Expected Result**: Roll numbers are consistent throughout the application.
