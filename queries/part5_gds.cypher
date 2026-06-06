// 5.1 PageRank

// Тимчасові ребра між фільмами, які разом отримували високі оцінки.
MATCH (m1:Movie)<-[r1:RATED]-(u:User)-[r2:RATED]->(m2:Movie)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(m1) < id(m2)
WITH m1, m2, count(u) AS weight
WHERE size([(m1)<-[:RATED]-() | 1]) > 20
  AND size([(m2)<-[:RATED]-() | 1]) > 20
WITH m1, m2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (m1)-[co:CO_RATED]->(m2)
SET co.weight = weight;

CALL gds.graph.project(
  'movieGraph',
  'Movie',
  { CO_RATED: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;

CALL gds.pageRank.stream('movieGraph', {
  maxIterations: 20,
  dampingFactor: 0.85,
  relationshipWeightProperty: 'weight'
})
YIELD nodeId, score
WITH gds.util.asNode(nodeId) AS movie, score
RETURN movie.title, movie.year, round(score * 10000) / 10000 AS pageRank
ORDER BY pageRank DESC
LIMIT 20;

// Прибираємо за собою
CALL gds.graph.drop('movieGraph');
MATCH ()-[co:CO_RATED]-() DELETE co;


// 5.2 Louvain

MATCH (u1:User)-[r1:RATED]->(m:Movie)<-[r2:RATED]-(u2:User)
WHERE r1.rating >= 4 AND r2.rating >= 4 AND id(u1) < id(u2)
WITH u1, u2, count(m) AS weight
WHERE weight >= 3
WITH u1, u2, weight
ORDER BY weight DESC
LIMIT 50000
MERGE (u1)-[sim:SIMILAR]->(u2)
SET sim.weight = weight;

CALL gds.graph.project(
  'userSimilarity',
  'User',
  { SIMILAR: { orientation: 'UNDIRECTED', properties: 'weight' } }
)
YIELD graphName, nodeCount, relationshipCount;

CALL gds.louvain.write('userSimilarity', {
  writeProperty: 'communityId',
  relationshipWeightProperty: 'weight'
})
YIELD communityCount, modularity;

MATCH (u:User)
WHERE u.communityId IS NOT NULL
WITH u.communityId AS community, count(u) AS size
ORDER BY size DESC
LIMIT 10
RETURN community, size;

// Жанри для кількох знайдених спільнот
MATCH (u:User)
WHERE u.communityId IS NOT NULL
WITH u.communityId AS community, count(u) AS size
ORDER BY size DESC
LIMIT 10
WITH collect(community) AS topCommunities

MATCH (u:User)-[r:RATED]->(m:Movie)-[:HAS_GENRE]->(g:Genre)
WHERE r.rating >= 4 AND u.communityId IN topCommunities
WITH u.communityId AS community, g.name AS genre, count(*) AS votes
ORDER BY community, votes DESC
WITH community, collect({genre: genre, votes: votes})[0..3] AS topGenres
RETURN community,
       [x IN topGenres | x.genre + ' (' + toString(x.votes) + ')'] AS top3Genres
ORDER BY community;

// Прибираємо за собою
CALL gds.graph.drop('userSimilarity');
MATCH ()-[sim:SIMILAR]-() DELETE sim;


// 5.3 Dijkstra

// Проєкція без SIMILAR, тільки User-Movie.
CALL gds.graph.project(
  'userMovieGraph',
  ['User', 'Movie'],
  { RATED: { orientation: 'UNDIRECTED' } }
)
YIELD graphName, nodeCount, relationshipCount;

// Пара 1: userId 1 → userId 500
MATCH (source:User {userId: 1}), (target:User {userId: 500})
CALL gds.shortestPath.dijkstra.stream('userMovieGraph', {
  sourceNode: source,
  targetNode: target
})
YIELD nodeIds, totalCost
RETURN
  [nodeId IN nodeIds |
    CASE
      WHEN gds.util.asNode(nodeId):User  THEN 'User '  + toString(gds.util.asNode(nodeId).userId)
      WHEN gds.util.asNode(nodeId):Movie THEN 'Movie: ' + gds.util.asNode(nodeId).title
    END
  ] AS chain,
  size(nodeIds) - 1 AS hops,
  totalCost;


// Пара 2: userId 1 → userId 2000
MATCH (source:User {userId: 1}), (target:User {userId: 2000})
CALL gds.shortestPath.dijkstra.stream('userMovieGraph', {
  sourceNode: source,
  targetNode: target
})
YIELD nodeIds, totalCost
RETURN
  [nodeId IN nodeIds |
    CASE
      WHEN gds.util.asNode(nodeId):User  THEN 'User '  + toString(gds.util.asNode(nodeId).userId)
      WHEN gds.util.asNode(nodeId):Movie THEN 'Movie: ' + gds.util.asNode(nodeId).title
    END
  ] AS chain,
  size(nodeIds) - 1 AS hops,
  totalCost;

// Пара 3: userId 100 → userId 5000
MATCH (source:User {userId: 100}), (target:User {userId: 5000})
CALL gds.shortestPath.dijkstra.stream('userMovieGraph', {
  sourceNode: source,
  targetNode: target
})
YIELD nodeIds, totalCost
RETURN
  [nodeId IN nodeIds |
    CASE
      WHEN gds.util.asNode(nodeId):User  THEN 'User '  + toString(gds.util.asNode(nodeId).userId)
      WHEN gds.util.asNode(nodeId):Movie THEN 'Movie: ' + gds.util.asNode(nodeId).title
    END
  ] AS chain,
  size(nodeIds) - 1 AS hops,
  totalCost;

// Прибираємо за собою
CALL gds.graph.drop('userMovieGraph');
