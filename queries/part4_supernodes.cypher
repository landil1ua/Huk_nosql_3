// Топ-20 фільмів за кількістю оцінок — шукаємо рекордсменів по вхідному ступеню
MATCH (m:Movie)<-[r:RATED]-()
WITH m, count(r) AS inDegree
ORDER BY inDegree DESC
LIMIT 20
RETURN m.movieId, m.title, m.year, inDegree;

// Топ-20 найактивніших юзерів — скільки фільмів встиг переглянути кожен
MATCH (u:User)-[r:RATED]->()
WITH u, count(r) AS outDegree
ORDER BY outDegree DESC
LIMIT 20
RETURN u.userId, u.gender, u.age, u.occupation, outDegree;

// Жанри за кількістю фільмів — Drama і Comedy, схоже, і є нашими прихованими супервузлами
MATCH (g:Genre)<-[r:HAS_GENRE]-()
WITH g, count(r) AS movieCount
ORDER BY movieCount DESC
RETURN g.name, movieCount;

// Гістограма розподілу оцінок: скільки фільмів потрапило в кожен діапазон ступенів
MATCH (m:Movie)<-[r:RATED]-()
WITH m, count(r) AS deg
WITH
  CASE
    WHEN deg < 10   THEN '< 10'
    WHEN deg < 50   THEN '10–49'
    WHEN deg < 200  THEN '50–199'
    WHEN deg < 500  THEN '200–499'
    WHEN deg < 1000 THEN '500–999'
    ELSE                 '1000+'
  END AS bucket,
  count(m) AS movieCount
RETURN bucket, movieCount
ORDER BY movieCount DESC;
