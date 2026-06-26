CREATE TABLE movies (
    id INTEGER PRIMARY KEY,
    imdb_id TEXT,
    title TEXT,
    budget NUMERIC,
    revenue NUMERIC,
    release_date DATE,
    runtime NUMERIC,
    popularity NUMERIC,
    vote_average NUMERIC,
    vote_count INTEGER,
    original_language TEXT,
    status TEXT
);

CREATE TABLE genres (
    genre_id INTEGER PRIMARY KEY,
    genre_name TEXT
);

CREATE TABLE movie_genres (
    movie_id INTEGER,
    genre_id INTEGER
);

CREATE TABLE production_companies (
    company_id INTEGER PRIMARY KEY,
    company_name TEXT
);

CREATE TABLE movie_production_companies (
    movie_id INTEGER,
    company_id INTEGER
);

CREATE TABLE movie_production_countries (
    movie_id INTEGER,
    country_iso TEXT,
    country_name TEXT
);

CREATE TABLE movie_spoken_languages (
    movie_id INTEGER,
    language_iso TEXT,
    language_name TEXT
);

CREATE TABLE movie_cast (
    movie_id INTEGER,
    actor_name TEXT,
    character_name TEXT,
    gender INTEGER,
    cast_order INTEGER
);

CREATE TABLE movie_crew (
    movie_id INTEGER,
    name TEXT,
    job TEXT,
    department TEXT,
    gender INTEGER
);

CREATE TABLE movie_keywords (
    movie_id INTEGER,
    keyword TEXT
);

CREATE TABLE links (
    movie_id INTEGER,
    imdb_id TEXT,
    tmdb_id INTEGER
);

CREATE TABLE ratings (
    user_id INTEGER,
    movie_id INTEGER,
    rating NUMERIC,
    timestamp BIGINT
);