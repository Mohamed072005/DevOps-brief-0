-- insert-demo-data.sql
-- Script pour insérer les données de démonstration dans la table users

USE demo_db;

-- Insertion des utilisateurs de test
INSERT INTO users (nom, email) VALUES
('Alice Martin', 'alice.martin@email.com'),
('Bob Dubois', 'bob.dubois@email.com'),
('Claire Moreau', 'claire.moreau@email.com'),
('David Bernard', 'david.bernard@email.com'),
('Emma Petit', 'emma.petit@email.com'),
('François Roux', 'francois.roux@email.com'),
('Gabrielle Simon', 'gabrielle.simon@email.com'),
('Henri Michel', 'henri.michel@email.com'),
('Isabelle Laurent', 'isabelle.laurent@email.com'),
('Julien Lefebvre', 'julien.lefebvre@email.com');

-- Vérification des données insérées
SELECT COUNT(*) as 'Nombre d\'utilisateurs' FROM users;
SELECT * FROM users ORDER BY date_creation;