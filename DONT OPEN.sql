CREATE DATABASE heartprint_system;


-- ================================
-- USERS TABLE  (بيانات المستخدم الأساسية)
-- ================================
CREATE TABLE Users (
    user_id INT IDENTITY(1,1) PRIMARY KEY,               -- رقم المستخدم
    national_id NVARCHAR(20) UNIQUE NOT NULL,            -- الرقم القومي
    name NVARCHAR(100) NOT NULL,                         -- اسم المستخدم
    email NVARCHAR(150) UNIQUE NOT NULL,                 -- البريد الإلكتروني
    password_hash NVARCHAR(255) NOT NULL,                -- كلمة المرور (مشفرة)
    date_of_birth DATE NOT NULL,                         -- تاريخ الميلاد
    smoker BIT NOT NULL,                                 -- مدخن؟ 1 أو 0
    medical_history NVARCHAR(MAX),                       -- التاريخ المرضي
    face_id VARBINARY(MAX) NULL,                         -- بصمة الوجه
    fingerprint_template VARBINARY(MAX) NULL,            -- بصمة الإصبع
    created_at DATETIME2 DEFAULT SYSDATETIME(),          -- وقت إنشاء الحساب
    updated_at DATETIME2 NULL                            -- آخر تحديث للبيانات
);

-- ================================
-- HEARTPRINT RAW ECG SIGNALS  
-- (الإشارة الخام القادمة من جهاز ECG)
-- ================================
CREATE TABLE ECG_Signal (
    ECG_id INT IDENTITY(1,1) PRIMARY KEY,                -- رقم الإشارة
    user_id INT NOT NULL,                                -- صاحب الإشارة
    raw_ecg_signal VARBINARY(MAX) NOT NULL,              --        (json) الإشارة الخام (bytes)
    timestamp_recorded DATETIME2 NOT NULL,               -- وقت القراءات
    device_connected BIT NOT NULL,                       -- هل الجهاز متصل؟
    collected_by_cpp BIT NOT NULL,                       -- هل تم جمعها بواسطة الجهاز؟
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

-- ================================
-- PROCESSED ECG FEATURES  
-- (القراءات المعالجة )
-- ================================
CREATE TABLE Processed_ECG (
    Processed_id INT IDENTITY(1,1) PRIMARY KEY,          -- رقم العملية
    ECG_id INT NOT NULL,                                 -- الإشارة المرتبطة
    user_id INT NOT NULL,                                -- صاحب الإشارة
    bpm INT NOT NULL,                                    -- نبض القلب
    --signal_features NVARCHAR(MAX) NULL,                  -- الخصائص المستخرجة (Features)
    raw_ecg_signal VARBINARY(MAX) NOT NULL,              --        (json) الإشارة المفلتره (bytes)

    ml_prediction VARCHAR(20) NOT NULL                   -- نتيجة ML (مطابقة/غير مطابقة)
        CHECK (ml_prediction IN ('match', 'no match')),  
    
    match_confidence DECIMAL(10,6) NOT NULL,              -- نسبة الثقة في التنبؤ (دقيقة)
  
    
    processed_flag DATETIME2 DEFAULT SYSDATETIME(),      -- وقت المعالجة

    FOREIGN KEY (ECG_id) REFERENCES ECG_Signal(ECG_id),
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

-- ================================
-- ACCESS LOGS  
-- (عمليات الدخول والخروج)
-- ================================
CREATE TABLE Login_Session (
    log_id INT IDENTITY(1,1) PRIMARY KEY,                -- رقم الجلسة
    user_id INT NOT NULL,                                -- صاحب الجلسة
    login_time DATETIME2 DEFAULT SYSDATETIME(),          -- وقت الدخول
    logout_time DATETIME2 NULL,                          -- وقت الخروج
    authorized BIT NOT NULL,                             -- هل تم السماح بالدخول؟
    reason NVARCHAR(255) NULL,                           -- سبب الرفض لو موجود
    device_info NVARCHAR(MAX) NULL,                      -- بيانات الجهاز المستخدم
    created_at DATETIME2 NOT NULL DEFAULT SYSDATETIME(), -- وقت التسجيل
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

-- ================================
-- DEVICE HEALTH DATA  
-- (علامات الحيوية)
-- ================================
CREATE TABLE Health_Data (
    health_id INT IDENTITY(1,1) PRIMARY KEY,             -- رقم السجل
    user_id INT NOT NULL,                                -- صاحب السجل
    heart_rate_bpm INT NOT NULL,                         -- نبض القلب
    blood_pressure NVARCHAR(20),                         -- ضغط الدم
    recorded_at DATETIME2 DEFAULT SYSDATETIME(),         -- وقت القياس
    notes NVARCHAR(MAX) NULL,                            -- ملاحظات
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

-- ================================
-- Verification  
-- (محاولات التحقق - بصمة قلب / كلمة سر)
-- ================================
CREATE TABLE Verification (
    verification_id INT IDENTITY(1,1) PRIMARY KEY,       -- رقم المحاولة

    user_id INT NOT NULL,                                -- المستخدم
    FOREIGN KEY (user_id) REFERENCES Users(user_id),

    method NVARCHAR(20) NOT NULL                         -- نوع التحقق
        CHECK (method IN ('heartprint', 'password')),    

    success BIT NOT NULL,                                -- 1 = نجح، 0 = فشل
    attempt_time DATETIME2 DEFAULT SYSDATETIME()            -- وقت المحاولة
);

-- ================================
-- Technical Support  
-- (تذاكر الدعم الفني)
-- ================================
CREATE TABLE Support_Tickets (
    ticket_id INT IDENTITY(1,1) PRIMARY KEY,             -- رقم التذكرة
    user_id INT NOT NULL,                                -- صاحب البلاغ
    subject NVARCHAR(200) NOT NULL,                      -- عنوان المشكلة
    message NVARCHAR(MAX) NOT NULL,                      -- رسالة المستخدم
    is_resolved BIT NOT NULL DEFAULT 0,                  -- حالة التذكرة
    created_at DATETIME2 DEFAULT SYSDATETIME(),          -- وقت الإنشاء
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

-- ================================
-- DEVICE STATUS  
-- (حالة الجهاز المتصل)
-- ================================
CREATE TABLE Device_Status (
    device_id INT IDENTITY(1,1) PRIMARY KEY,             -- رقم الجهاز
    user_id INT NOT NULL,                                -- المستخدم
    device_connected BIT NOT NULL,                       -- هل الجهاز متصل؟
    last_sync DATETIME2 DEFAULT SYSDATETIME(),           -- آخر مزامنة
    FOREIGN KEY (user_id) REFERENCES Users(user_id)
);

-- ================================
-- AUTHENTICATION METHODS  
-- (طرق التحقق المخزنة للمستخدم)
-- ================================
CREATE TABLE AuthMethods (
    auth_id INT IDENTITY(1,1) PRIMARY KEY,               -- رقم الطريقة
    user_id INT NOT NULL,                                -- صاحب الطريقة
    fingerprint VARBINARY(MAX) NULL,                     -- بصمة الإصبع
    face_id VARBINARY(MAX) NULL,                         -- بصمة الوجه
    ECG_id INT NULL,                                     -- مرجع لعملية ECG
    
    FOREIGN KEY (user_id) REFERENCES Users(user_id),
    FOREIGN KEY (ECG_id) REFERENCES ECG_Signal(ECG_id)
);

-- ================================
-- APP INFORMATION  
-- (معلومات التطبيق)
-- ================================
CREATE TABLE App_Info (
    info_id INT IDENTITY(1,1) PRIMARY KEY,               -- رقم السجل
    version NVARCHAR(20) NOT NULL,                       -- إصدار التطبيق
    description NVARCHAR(MAX) NULL                       -- وصف إضافي
);

-- ================================
-- Signal Analysis
-- (تحليل الاشاره)
-- ================================
CREATE TABLE Signal_Analysis(
    Analysis_id INT IDENTITY(1,1),
    ECG_id INT NULL,
    user_id INT NOT NULL,
    mean_RR DECIMAL(10,6) NOT NULL,                        --الزمن بين كل نبضتين  )بالثواني)
    heart_rate_bpm INT NOT NULL CHECK( heart_rate_bpm BETWEEN 20 AND 250),     --عذذ النبضات في الذقيقه
    max_val DECIMAL(10,6) NOT NULL,                        -- اقصي قيمه للاشاره 
    min_val DECIMAL(10,6) NOT NULL,                        -- اقل قيمه للاشاره 
    mean_val DECIMAL(10,6) NOT NULL,                       --المتوسط العام للاشاره 
    std_dev DECIMAL(10,6) NOT NULL,                        --الانحراف المعايري او التغير العام في الاشاره 
    num_beats INT NOT NULL CHECK (num_beats>=0),           -- عذذ النبضات  في وقت  التحليل 
    ANALYZED_AT DATETIME2 NOT NULL DEFAULT SYSDATETIME(),


    FOREIGN KEY (user_id) REFERENCES Users(user_id),
    FOREIGN KEY (ECG_id) REFERENCES ECG_Signal(ECG_id)
     );

INSERT INTO Users (national_id, name, email, password_hash, date_of_birth, smoker, medical_history)
VALUES ();
INSERT INTO ECG_Signal (user_id, raw_ecg_signal, timestamp_recorded, device_connected, collected_by_cpp)
VALUES ();
INSERT INTO Processed_ECG (ECG_id ,user_id, bpm,raw_ecg_signal, ml_prediction, match_confidence,processed_flag)
VALUES ();                                                 --, signal_features
INSERT INTO login_session (user_id, authorized, reason, device_info)
VALUES ();
INSERT INTO Health_Data (user_id, heart_rate_bpm, blood_pressure, notes)
VALUES ();
INSERT INTO Verification (user_id, method, success)
VALUES ();
INSERT INTO Support_Tickets (user_id, subject, message)
VALUES ();
INSERT INTO Device_Status (user_id, device_connected)
VALUES ();
INSERT INTO AuthMethods (user_id, fingerprint, face_id, ECG_id)
VALUES ();
INSERT INTO App_Info (version, description)
VALUES ();
INSERT INTO Signal_Analysis(mean_RR,heart_rate_bpm,max_val,min_val,mean_val,std_dev,num_beats,ANALYZED_AT)
VALUES ();