CREATE TABLE IF NOT EXISTS usuario (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100) NOT NULL,
    email VARCHAR(150) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) DEFAULT 'espectador',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS peliculas (
    id SERIAL PRIMARY KEY,
    title VARCHAR(200) NOT NULL,
    director VARCHAR(150),
    year INT,
    category VARCHAR(100),
    synopsis TEXT,
    poster_url VARCHAR(255)
);

CREATE TABLE IF NOT EXISTS votos (
    id SERIAL PRIMARY KEY,
    user_id INT NOT NULL REFERENCES usuario(id) ON DELETE CASCADE,
    movie_id INT NOT NULL REFERENCES peliculas(id) ON DELETE CASCADE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE(user_id, movie_id)
);

INSERT INTO usuario (name, email, password_hash, role) VALUES
('Martín Fuentes', 'martin@sienna.cl', '123456', 'admin'),
('Luis Jurado', 'luis@sienna.cl', '123456', 'espectador')
ON CONFLICT (email) DO NOTHING;

INSERT INTO peliculas (id, title, director, year, category, synopsis, poster_url) VALUES
(1, 'La Memoria Infinita', 'Maite Alberdi', 2023, 'Mejor Largometraje Documental', 'Historia de amor y memoria entre Augusto Góngora y Paulina Urrutia.', 'peli1.jpg'),
(2, 'Los Colonos', 'Felipe Gálvez', 2023, 'Mejor Largometraje Ficción', 'Crónica histórica ambientada en Tierra del Fuego a inicios del siglo XX.', 'peli2.jpg'),
(3, 'El Conde', 'Pablo Larraín', 2023, 'Mejor Dirección', 'Sátira oscura en blanco y negro sobre la historia reciente de Chile.', 'peli3.jpg')
ON CONFLICT (id) DO NOTHING;

SELECT setval('peliculas_id_seq', (SELECT MAX(id) FROM peliculas));

INSERT INTO reviews (movie_id, user_name, comment) VALUES
(1, 'Martín Fuentes', 'Emotiva, honesta y con una fotografía impecable.'),
(2, 'Luis Jurado', 'Una puesta en escena cruda y visualmente impactante.')
ON CONFLICT DO NOTHING;
