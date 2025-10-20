-- comp9311 22T1 Project 1
--
-- MyMyUNSW Solutions


-- Q1:
CREATE OR REPLACE VIEW Q1(unswid, longname) 
--在room_facilities数据表里查找出facilities = 19的room，并连接到rooms数据表，输出room数据表的的unswid和longname；room_facilities数据表里的room和rooms数据表里的的id连接。
AS
WITH AirConditionedFacilityID AS (
    SELECT f.id
    FROM facilities f
    WHERE f.description = 'Air-conditioned'
)
SELECT r.unswid, r.longname
FROM rooms r
JOIN room_facilities rf ON r.id = rf.room
WHERE rf.facility IN (SELECT id FROM AirConditionedFacilityID)
;
--... SQL statements, possibly using other views/functions defined by you ...

-- Q2:
--从class_types数据表里筛选出description为Studio的id，然后作为classes数据表里的ctype与classes连接；再筛选出同一个course编号下class所在room的building，并限制COUNT(DISTINCT building) >= 3。
CREATE OR REPLACE VIEW Q2 (course_id)
AS
WITH Studio_Type_ID AS (
    SELECT id FROM class_types WHERE description = 'Studio'
),
Studio_Classes AS (
    SELECT c.id, c.course, r.building
    FROM classes c
    JOIN rooms r ON c.room = r.id
    WHERE c.ctype = (SELECT id FROM Studio_Type_ID)
),
Unique_Buildings_Per_Course AS (
    SELECT course, COUNT(DISTINCT building) as building_count
    FROM Studio_Classes
    GROUP BY course
)
SELECT ubpc.course
FROM Unique_Buildings_Per_Course ubpc
WHERE ubpc.building_count >= 3
;

-- Q3:
--思路：
--1. 创建新CTE：Student_ID，在people数据表里筛选出名字为Hemma Margareta的id，
--2. 创建新CTE：Courses_Taken，筛选出Student_ID对应course_enrolments数据表里的student，找到所有的course；
--3. 创建新CTE：Staff_Taught，筛选出Staff_Taught对应course_staff数据表里的course所属staff；
--4. 对应people里的unswid, name并输出
--... SQL statements, possibly using other views/functions defined by you ...
CREATE OR REPLACE VIEW Q3 (unswid, name)
AS
WITH Student_ID AS (
    SELECT id
    FROM people
    WHERE name = 'Hemma Margareta'
),
Courses_Taken AS (
    SELECT ce.course
    FROM course_enrolments ce
    WHERE ce.student = (SELECT id FROM Student_ID)
),
Staff_Taught AS (
    SELECT cs.staff
    FROM course_staff cs
    WHERE cs.course IN (SELECT course FROM Courses_Taken)
)
SELECT p.unswid, p.name
FROM people p
WHERE p.id IN (SELECT staff FROM Staff_Taught)
;

-- Q4:
 --思路
 --1. 创建CTE：Kensington_Buildings在buildings数据表里筛选出网格参考号以 'C' 开头的id，作为rooms数据表的building与rooms连接；
 --2. 创建CTE：Existing_Facilities，筛选出id，作为room_facilities数据表的room与room_facilities连接，并筛选出facility，作为facilities数据表的id与facilities连接，筛选出description
CREATE OR REPLACE VIEW Q4 (facility)
AS
WITH Kensington_Buildings AS (
    SELECT id FROM buildings WHERE gridref LIKE 'C%'
),
Existing_Facilities AS (
    SELECT f.description
    FROM facilities f
    JOIN room_facilities rf ON f.id = rf.facility
    JOIN rooms r ON rf.room = r.id
    JOIN buildings b ON r.building = b.id
    WHERE b.id IN (SELECT id FROM Kensington_Buildings)
)
SELECT DISTINCT f.description
FROM facilities f
WHERE NOT EXISTS (SELECT * FROM Existing_Facilities ef WHERE ef.description = f.description)
--... SQL statements, possibly using other views/functions defined by you ...
;

--Q5:
--思路：
--1. 创建CTE：Course_Convenors，查询 staff_roles 表并筛选出name为  "Course Convenor" 的id；
--2. 创建CTE：Convenor_Courses，连接 course_staff 表，并筛选出staff和负责课程的数量，然后筛选出count(course)最多的staff；
--3. 连接到people表，查找people数据表的id，输出name和count(course)
create or replace view Q5(name, ncourses)
as
WITH Course_Convenors AS (
    SELECT id
    FROM staff_roles
    WHERE name = 'Course Convenor'
),
Convenor_Courses AS (
    SELECT cs.staff, COUNT(cs.course) as num_courses
    FROM course_staff cs
    JOIN Course_Convenors cc ON cs.role = cc.id
    GROUP BY cs.staff
),
Max_Courses AS (
    SELECT MAX(num_courses) as max_courses
    FROM Convenor_Courses
)
SELECT p.name, cc.num_courses
FROM people p
JOIN Convenor_Courses cc ON p.id = cc.staff
JOIN Max_Courses mc ON cc.num_courses = mc.max_courses
--... SQL statements, possibly using other views/functions defined by you ...
;

-- Q6:
--思路：
--1. 创建新CTE：School_IDs，查询 orgunit_types 表并筛选出name为  "School" 的记录，记录id；
--2. 创建新CTE：Stream_Counts，将School_IDs中的id作为orgunit数据表的utype与orgunit连接，筛选出id，然后作为streams数据表里的offeredby与streams连接；
--3. 创建新CTE：CS_Stream_Count，查询stream表筛选出同一个offeredby下（streams的offeredby通过orgunit数据表的id与orgunit连接）streams里longname = ‘School of Computer Science and Engineering’并输出分流的数量，；
--4. 筛选出分流数量比CS_Stream_Count多的学校，输出longname和count(steams)
create or replace view Q6(school_name, stream_count)
as
WITH School_IDs AS (
    SELECT ou.id
    FROM orgunit_types ot
    JOIN orgunits ou ON ot.id = ou.utype
    WHERE ot.name = 'School'
),
Stream_Counts AS (
    SELECT ou.longname AS school_name,
           COUNT(s.id) AS stream_count
    FROM orgunits ou
    JOIN streams s ON ou.id = s.offeredby
    WHERE ou.id IN (SELECT id FROM School_IDs)
    GROUP BY ou.longname
),

CS_Stream_Count AS (
    SELECT COUNT(*) AS cs_stream_count
    FROM streams s
    JOIN orgunits ou ON s.offeredby = ou.id
    WHERE ou.longname = 'School of Computer Science and Engineering'
)
SELECT sc.school_name, sc.stream_count
FROM Stream_Counts sc
WHERE sc.stream_count > (SELECT cs_stream_count FROM CS_Stream_Count)
;
--... SQL statements, possibly using other views/functions defined by you ...


-- Q7:
--思路：
--1. 查询orgunit数据表并筛选出longname = 'School of Computer Science and Engineering'的id，
--2. 作为subject数据表的offeredby与subject连接，并筛选出career = 'PG'的id，然后通过courses数据表里的subject与courses连接，
--3. 在semester数据表里筛选出name = 'sem1 2010'的id（为164）；
--4. 然后通过course_enrolments数据表里的course与course_enrolments连接，
--5. 筛选出同一个courses下mark的平均值（学生数量要大于等于10人），最后输出subject.code和平均分
create or replace view Q7(subject_code, avg_mark)
as
SELECT s.code AS subject_code, ROUND(AVG(COALESCE(ce.mark, 0)), 2) AS avg_mark
FROM Subjects s
JOIN Orgunits o ON s.offeredby = o.id
JOIN Courses c ON s.id = c.subject
JOIN Course_Enrolments ce ON c.id = ce.course
JOIN Semesters sem ON c.semester = sem.id
WHERE o.longname = 'School of Computer Science and Engineering'
AND s.career = 'PG'
AND sem.name = 'Sem1 2010'
GROUP BY s.code
HAVING COUNT(DISTINCT ce.student) >= 10
ORDER BY s.code
;
--... SQL statements, possibly using other views/functions defined by you ...


-- Q8:
--思路：
--1. 创建临时表S1和S2，S1存储2008年第1学期各科目的平均成绩，S2存储2008年第2学期各科目的平均成绩。
--2. 在orgunit数据表筛选出o.longname IN ('School of Chemistry', 'School of Accounting')，确保只有来自这两个学院的科目被纳入统计。
--3. 使用(avg_mark_s2 - avg_mark_s1) / avg_mark_s1公式计算增长率，并使用ROUND()函数四舍五入到四位小数。
--4. 输出增长率最高的科目(subject.code)。
create or replace view Q8(subject_code, inc_rate)
as
WITH S1 AS (
    SELECT s.code AS subject_code,
           AVG(ce.mark) AS avg_mark_s1
    FROM Subjects s
	JOIN orgunits o ON s.offeredby = o.id
    JOIN Courses c ON s.id = c.subject
    JOIN Course_Enrolments ce ON c.id = ce.course
    JOIN Semesters sem ON c.semester = sem.id
    WHERE sem.name = 'Sem1 2008'
          AND o.longname IN ('School of Chemistry', 'School of Accounting')
          AND ce.mark IS NOT NULL
    GROUP BY s.code
),
S2 AS (
    SELECT s.code AS subject_code,
           AVG(ce.mark) AS avg_mark_s2
    FROM Subjects s
    JOIN Orgunits o ON s.offeredby = o.id
    JOIN Courses c ON s.id = c.subject
    JOIN Course_Enrolments ce ON c.id = ce.course
    JOIN Semesters sem ON c.semester = sem.id
    WHERE sem.name = 'Sem2 2008'
          AND o.longname IN ('School of Chemistry', 'School of Accounting')
          AND ce.mark IS NOT NULL
    GROUP BY s.code
)

SELECT S1.subject_code,
       ROUND((S2.avg_mark_s2 - S1.avg_mark_s1) / S1.avg_mark_s1, 4) AS inc_rate
FROM S1
JOIN S2 ON S1.subject_code = S2.subject_code
ORDER BY inc_rate DESC
LIMIT 1

--... SQL statements, possibly using other views/functions defined by you ...
;

-- Q9:
--思路；
--1. 查询subject数据表并筛选出所有科目代码（code）以comp开头的科目的id，作为courses数据表里的subject与courses连接，筛选id
--2. 查询people数据表里title = Dr的unswid，作为course_staff数据表里的staff与course_staff连接；查询staff_roles数据表里name包含Lecturer的id，作为course_staff数据表里的role与course_staff连接，从这两个来筛选course，course作为courses数据表里的id与courses连接，筛选id
--3. 然后作为classes数据表的course与classes连接，筛选出class
--4. 查询class_types 数据表并筛选出 unswid = LAB的id，作为classes数据表里的ctype与classes连接，筛选出class
--5. lab_time_per_week用classes数据表里的dayofwk*(endtime-starttime)得出，
--6. classes数据表的startdate与semesters数据表的starting连接
--7. 最后输出People.name, Subject.code, Semester.year,Semester.term,lab_time_per_week
create or replace view Q9(name, subject_code, year, term, lab_time_per_week)
as
WITH CompCourse AS (
    -- 找到所有科目代码以 COMP 开头的科目，并连接到 courses 表
    SELECT c.*
    FROM courses c
    JOIN Subjects s ON c.subject = s.id
    WHERE s.code LIKE 'COMP%'
),
DrLecturers AS (
    SELECT cs.staff
    FROM People p
    INNER JOIN Course_Staff cs ON p.id = cs.staff
    INNER JOIN Staff_roles sr ON cs.role = sr.id
    WHERE p.title = 'Dr' AND sr.name LIKE '%Lecturer%'
), 
LabClasses AS (
    -- 找到所有类型为 LAB 的课程
    SELECT cl.course, cl.id, cl.dayofwk, cl.starttime, cl.endtime
    FROM Classes cl
    INNER JOIN Class_Types ct ON cl.ctype = ct.id
    WHERE ct.unswid = 'LAB'
), 
FilteredCourses AS (
    SELECT cs.course, cs.staff
    FROM Course_Staff cs
    INNER JOIN CompCourse cc ON cs.course = cc.id
    INNER JOIN DrLecturers dl ON cs.staff = dl.staff
	INNER JOIN LabClasses lc ON cs.course = lc.course
)
SELECT p.name, s.code as subject_code, sem.year, sem.term, sum(lab_classes.dayofwk * (lab_classes.endtime - lab_classes.starttime)) as lab_time_per_week
FROM People p
INNER JOIN Course_Staff cs ON p.id = cs.staff
INNER JOIN FilteredCourses fc ON cs.course = fc.course
INNER JOIN Courses c ON cs.course = c.id
INNER JOIN Subjects s ON c.subject = s.id
INNER JOIN Semesters sem ON c.semester = sem.id
INNER JOIN LabClasses lab_classes ON c.id = lab_classes.course
GROUP BY p.name, s.code, sem.year, sem.term
--... SQL statements, possibly using other views/functions defined by you ...
;

-- Q10:
--思路：
--1. 查询subject数据表并筛选出所有科目代码（code）以comp开头的科目的id，作为courses数据表里的subject与courses连接，筛选id
--2. 查询course数据表，筛选出subject相同的id（有很多个subject），作为course_enrolments数据表里的course与course_enrolments连接，筛选每一个subject下学生数量最多的course（计算count(ce.student)最多且count(ce.student)>150,不符合要求的直接舍去）
--3. 从courses表里查找符合要求的course的semester，作为Semesters数据表里的id与course_enrolments连接，查找对应的year和term
--4. 计算fail_rate（此时不考虑mark为[null]的学生），输出subject_code, year, term, fail_rate
create or replace view Q10(subject_code, year, term, fail_rate)
as
WITH CompCourses AS (
    -- 找到所有科目代码以 COMP 开头的科目，并连接到 courses 表
    SELECT c.*, s.code AS subject_code
    FROM courses c
    JOIN Subjects s ON c.subject = s.id
    WHERE s.code LIKE 'COMP%'
),
FilteredEnrollments AS (
    SELECT ce.course, s.year, s.term, ce.mark, c.subject
    FROM Course_Enrolments ce
    INNER JOIN Courses c ON ce.course = c.id
    INNER JOIN Semesters s ON c.semester = s.id
    WHERE c.subject IN (SELECT subject FROM CompCourses)
    --这时候空值要考虑
),

MaxEnrolledTerms AS (
    SELECT fet.course, fet.year, fet.term, fet.subject, COUNT(*) AS enrolled_students, COUNT(CASE WHEN fet.mark IS NOT NULL THEN 1 ELSE NULL END) AS mark_students
	FROM FilteredEnrollments fet
    GROUP BY fet.course, fet.year, fet.term, fet.subject
    HAVING COUNT(*) > 150
),

-- 在每个subjects中挑选出注册学生最多的course
TopEnrolledTerms AS (
    SELECT *
    FROM MaxEnrolledTerms
    WHERE enrolled_students = (
        SELECT MAX(enrolled_students)
        FROM MaxEnrolledTerms mt
        WHERE mt.subject = MaxEnrolledTerms.subject
    )
),

ValidMarks AS (
    SELECT course, year, term, subject, mark
    FROM FilteredEnrollments
    WHERE mark IS NOT NULL
),
FailedStudents AS (
    SELECT vm.course, vm.year, vm.term, vm.subject, COUNT(*) AS failed_students
    FROM ValidMarks vm
    WHERE vm.mark < 50 
    GROUP BY vm.course, vm.year, vm.term, vm.subject
),
FailRate AS (
    SELECT DISTINCT
        cc.subject_code, 
        tet.year, 
        tet.term, 
        ROUND(COALESCE(CAST(fs.failed_students AS numeric) / tet.mark_students, 0), 4) AS fail_rate
    FROM TopEnrolledTerms tet
	INNER JOIN CompCourses cc ON tet.subject = cc.subject
    LEFT JOIN FailedStudents fs ON tet.course = fs.course AND tet.year = fs.year AND tet.term = fs.term AND tet.subject = fs.subject
)
SELECT * FROM FailRate
--... SQL statements, possibly using other views/functions defined by you ...
;