// Запит 1: Топ трилерів (середній рейтинг > 4.0, відсікаємо ноунейми, де менше 10 оцінок)
MATCH (g:Genre {name: 'Thriller'})<-[:HAS_GENRE]-(m:Movie)<-[r:RATED]-()
WITH m, avg(r.rating) AS avgRating, count(r) AS ratingCount
WHERE avgRating > 4.0 AND ratingCount >= 10
RETURN m.title, round(avgRating * 100) / 100 AS avgRating, ratingCount
ORDER BY avgRating DESC LIMIT 20;

// Запит 2: Фанати п'ятірок (хто вліпив 5 зірок більше ніж 50 фільмам)
MATCH (u:User)-[r:RATED]->(:Movie) WHERE r.rating = 5
WITH u, count(r) AS fiveStarCount WHERE fiveStarCount > 50
RETURN u.userId, fiveStarCount ORDER BY fiveStarCount DESC;

// Запит 3: Спільні високо оцінені фільми двох користувачів
MATCH (u1:User {userId: 1})-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User {userId: 2})
WHERE r1.rating >= 4 AND r2.rating >= 4
RETURN m.title, r1.rating, r2.rating, (r1.rating + r2.rating) AS totalScore
ORDER BY totalScore DESC;

// Запит 4: Топ-жанри (мінімум 1000 оцінок для статистичної надійності)
MATCH (g:Genre)<-[:HAS_GENRE]-(m:Movie)<-[r:RATED]-()
WITH g, avg(r.rating) AS avgRating, count(r) AS totalRatings WHERE totalRatings >= 1000
RETURN g.name, round(avgRating * 100) / 100 AS avgRating, totalRatings ORDER BY avgRating DESC;

// Запит 5: Колаборативна фільтрація. Шукаємо схожих за смаками людей, а потім їхні улюблені фільми
MATCH (target:User {userId: 1})-[r1:RATED]->(common:Movie)<-[r2:RATED]-(similar:User)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND similar <> target
WITH target, similar, count(common) AS shared
WHERE shared >= 5
WITH target, similar, shared
ORDER BY shared DESC LIMIT 20
MATCH (similar)-[r3:RATED]->(rec:Movie)
WHERE r3.rating >= 4 AND NOT (target)-[:RATED]->(rec)
WITH rec, count(similar) AS recommendedBy, avg(r3.rating) AS avgScore
RETURN rec.title, recommendedBy, round(avgScore * 100) / 100 AS avgScore
ORDER BY recommendedBy DESC LIMIT 20;

// Запит 6: Шлях від юзера до юзера через фільми (BFS у ширину)
MATCH path = shortestPath(
  (u1:User {userId: 1})-[:RATED*..10]-(u2:User {userId: 100})
)
RETURN
  [n IN nodes(path) |
    CASE
      WHEN n:User  THEN 'User ' + toString(n.userId)
      WHEN n:Movie THEN 'Movie: ' + n.title
      ELSE '?'
    END
  ] AS chain,
  length(path) AS hops;
