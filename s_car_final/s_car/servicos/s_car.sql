-- ============================================================
--  S-Car - banco de dados (MySQL 8)
--  Tabelas: marcas, carros, feeds, comentarios
--  A nota (1 a 10) fica em comentarios.nota: cada comentario carrega a
--  nota dada pelo usuario (no lugar da tabela "likes" do projeto base).
-- ============================================================

CREATE DATABASE IF NOT EXISTS `s_car`
  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE `s_car`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

--
-- Table structure for table `marcas`
--

DROP TABLE IF EXISTS `marcas`;
CREATE TABLE `marcas` (
  `id` int NOT NULL AUTO_INCREMENT,
  `nome` varchar(255) NOT NULL,
  `cor` char(7) NOT NULL DEFAULT '#808080',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_marcas_nome` (`nome`)
) ENGINE=InnoDB AUTO_INCREMENT=19 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Table structure for table `carros`
--

DROP TABLE IF EXISTS `carros`;
CREATE TABLE `carros` (
  `id` int NOT NULL AUTO_INCREMENT,
  `modelo` varchar(255) NOT NULL,
  `descricao` varchar(510) NOT NULL,
  `performance` varchar(255) NOT NULL,
  `ano` smallint unsigned NOT NULL,
  `velocidade_maxima` smallint unsigned NOT NULL,
  `imagem1` varchar(255) NOT NULL,
  `imagem2` varchar(255) DEFAULT NULL,
  `imagem3` varchar(255) DEFAULT NULL,
  `marca` int NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_carros_marcas_idx` (`marca`),
  CONSTRAINT `fk_carros_marcas` FOREIGN KEY (`marca`) REFERENCES `marcas` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=21 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Table structure for table `feeds`
--

DROP TABLE IF EXISTS `feeds`;
CREATE TABLE `feeds` (
  `id` int NOT NULL AUTO_INCREMENT,
  `data` datetime NOT NULL,
  `carro` int NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_feeds_carros_idx` (`carro`),
  CONSTRAINT `fk_feeds_carros` FOREIGN KEY (`carro`) REFERENCES `carros` (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=21 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Table structure for table `comentarios`
--

DROP TABLE IF EXISTS `comentarios`;
CREATE TABLE `comentarios` (
  `id` int NOT NULL AUTO_INCREMENT,
  `comentario` varchar(510) NOT NULL,
  `nota` tinyint unsigned NOT NULL,
  `feed` int NOT NULL,
  `nome` varchar(255) DEFAULT NULL,
  `conta` varchar(255) NOT NULL,
  `data` datetime NOT NULL,
  PRIMARY KEY (`id`),
  KEY `fk_comentarios_feeds_idx` (`feed`),
  CONSTRAINT `fk_comentarios_feeds` FOREIGN KEY (`feed`) REFERENCES `feeds` (`id`),
  CONSTRAINT `ck_comentarios_nota` CHECK ((`nota` between 1 and 10))
) ENGINE=InnoDB AUTO_INCREMENT=62 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

--
-- Dumping data
--

LOCK TABLES `marcas` WRITE;
INSERT INTO `marcas` VALUES
(1,'Ferrari','#D40000'),
(2,'Lamborghini','#E3B100'),
(3,'Porsche','#B8860B'),
(4,'Ford','#003478'),
(5,'Chevrolet','#C9A227'),
(6,'Toyota','#EB0A1E'),
(7,'Nissan','#C3002F'),
(8,'Honda','#CC0000'),
(9,'BMW','#1C69D4'),
(10,'Mercedes-Benz','#6D7A83'),
(11,'Bugatti','#1F3A93'),
(12,'McLaren','#FF8000'),
(13,'Audi','#BB0A30'),
(14,'Volkswagen','#001E50'),
(15,'Dodge','#D1171D'),
(16,'Aston Martin','#00665E'),
(17,'Tesla','#CC0000'),
(18,'Pagani','#7A6A53');
UNLOCK TABLES;

LOCK TABLES `carros` WRITE;
INSERT INTO `carros` VALUES
(1,'F40','Último Ferrari aprovado pessoalmente por Enzo Ferrari, criado para celebrar os 40 anos da marca. Carroceria leve em kevlar e fibra de carbono, sem luxos e totalmente focada na pista.','V8 2.9 biturbo de 478 cv; 0 a 100 km/h em cerca de 4,1 s.',1987,324,'ferrari_f40.jpeg',NULL,NULL,1),
(2,'Countach LP 5000 QV','Ícone do design em cunha dos anos 80, famoso pelas portas que abrem para cima (estilo tesoura). Foi o carro dos pôsteres de parede de uma geração inteira.','V12 5.2 de 455 cv; 0 a 100 km/h em cerca de 4,9 s.',1985,295,'lamborghini_countach.jpeg',NULL,NULL,2),
(3,'911 Carrera RS 2.7','Versão leve e homologada para corrida do 911, com o famoso ''rabo de pato'' traseiro. Hoje é um dos Porsches clássicos mais valorizados do mundo.','Boxer de 6 cilindros 2.7 com 210 cv; 0 a 100 km/h em cerca de 5,8 s.',1973,245,'porsche_911_rs.jpeg',NULL,NULL,3),
(4,'Mustang Shelby GT350','Versão de alto desempenho do Mustang preparada por Carroll Shelby, com as clássicas faixas de competição. Nasceu para dominar as pistas e virou símbolo dos muscle cars.','V8 4.7 de cerca de 306 cv; 0 a 100 km/h em cerca de 6,5 s.',1965,210,'ford_mustang_gt350.jpeg',NULL,NULL,4),
(5,'Corvette Stingray (C8)','Primeira geração do Corvette com motor central-traseiro. Entrega números de supercar por uma fração do preço dos rivais europeus.','V8 6.2 de cerca de 500 cv; 0 a 100 km/h em cerca de 2,9 s (Z51).',2020,312,'chevrolet_corvette_c8.jpeg',NULL,NULL,5),
(6,'Supra (A80)','Lenda dos esportivos japoneses, conhecida pelo motor 2JZ, capaz de aguentar potências enormes. Estrela de filmes e queridinha da cultura tuning.','6 cilindros 3.0 biturbo (2JZ-GTE), de 280 a 320 cv; 0 a 100 km/h em cerca de 5 s.',1993,250,'toyota_supra_a80.jpeg',NULL,NULL,6),
(7,'GT-R (R35)','Apelidado de ''Godzilla'', superou esportivos bem mais caros em pista graças à tração integral e ao câmbio de dupla embreagem.','V6 3.8 biturbo de 480 cv e tração integral; 0 a 100 km/h em cerca de 3,5 s.',2007,310,'nissan_gtr_r35.jpeg',NULL,NULL,7),
(8,'NSX','Primeiro esportivo de carroceria toda em alumínio. Desenvolvido com a ajuda de Ayrton Senna, provou que um supercarro podia ser confiável no dia a dia.','V6 3.0 VTEC de cerca de 270 a 280 cv; 0 a 100 km/h em cerca de 5,5 s.',1990,270,'honda_nsx.jpeg',NULL,NULL,8),
(9,'M3 (E30)','A primeira geração do M3 foi criada para homologar o carro nas competições de turismo. Equilíbrio e precisão que definiram a identidade da divisão M.','4 cilindros 2.3 de cerca de 200 cv; 0 a 100 km/h em cerca de 6,7 s.',1986,235,'bmw_m3_e30.jpeg',NULL,NULL,9),
(10,'300 SL ''Asa de Gaivota''','Famoso pelas portas que abrem para cima, foi um dos carros de produção mais rápidos de sua época e um dos primeiros com injeção direta de combustível.','6 cilindros 3.0 com injeção direta de 215 cv; 0 a 100 km/h em cerca de 9 s.',1954,260,'mercedes_300sl.jpeg',NULL,NULL,10),
(11,'Veyron 16.4','Quebrou a barreira dos 1.000 cv em um carro de rua e passou dos 400 km/h. Marcou uma nova era na busca pelo carro de produção mais rápido do mundo.','W16 8.0 quad-turbo de 1.001 cv; 0 a 100 km/h em cerca de 2,5 s.',2005,407,'bugatti_veyron.jpeg',NULL,NULL,11),
(12,'F1','Projetado por Gordon Murray, com posição de pilotagem central. Em 1998 se tornou o carro de produção mais rápido do mundo, recorde que durou anos.','V12 6.1 BMW de 627 cv; 0 a 100 km/h em cerca de 3,2 s.',1992,391,'mclaren_f1.jpeg',NULL,NULL,12),
(13,'R8 V10','Supercarro ''de todo dia'', com motor central e tração integral. Aparece em filmes e é elogiado pelo som do V10 e pela facilidade de dirigir.','V10 5.2 de 525 cv e tração integral quattro; 0 a 100 km/h em cerca de 3,9 s.',2009,316,'audi_r8_v10.jpeg',NULL,NULL,13),
(14,'Fusca 1300','O carro mais querido do Brasil. Simples, resistente e fácil de consertar, motorizou o país por décadas. A história do projeto começou em 1938, na Alemanha.','Motor boxer 1.3 a ar de cerca de 46 cv; 0 a 100 km/h em mais de 20 s.',1967,120,'volkswagen_fusca.jpeg',NULL,NULL,14),
(15,'Gol GTI','O esportivo que fez a cabeça dos brasileiros nos anos 90. Compacto, leve e com injeção eletrônica, virou objeto de desejo e é muito valorizado hoje.','4 cilindros 2.0 com injeção de cerca de 120 cv; 0 a 100 km/h em cerca de 9,5 s.',1989,190,'volkswagen_gol_gti.jpeg',NULL,NULL,14),
(16,'Challenger SRT Demon','Feito para a arrancada. Foi o primeiro carro de produção capaz de empinar as rodas dianteiras na largada, com direito a modo de pista dedicado.','V8 6.2 supercharged de até 840 hp; 0 a 100 km/h em cerca de 2,3 s.',2018,270,'dodge_demon.jpeg',NULL,NULL,15),
(17,'Ford GT','Releitura moderna do lendário GT40 que venceu Le Mans nos anos 60. Lançado para comemorar os 100 anos da Ford.','V8 5.4 supercharged de 550 hp; 0 a 100 km/h em cerca de 3,5 s.',2005,330,'ford_gt.jpeg',NULL,NULL,4),
(18,'DB5','Eternizado como o carro do agente 007 em ''Goldfinger''. Une elegância britânica e desempenho de grã-turismo.','6 cilindros 4.0 de cerca de 282 hp; 0 a 100 km/h em cerca de 7,1 s.',1963,230,'aston_martin_db5.jpeg',NULL,NULL,16),
(19,'Model S Plaid','Sedã elétrico que acelera mais que muitos supercarros. Mostra como a eletrificação mudou a corrida por desempenho.','Três motores elétricos, cerca de 1.020 hp; 0 a 100 km/h em cerca de 2,1 s.',2021,322,'tesla_model_s_plaid.jpeg',NULL,NULL,17),
(20,'Huayra','Hipercarro italiano feito à mão, com carroceria em fibra de carbono e aerofólios ativos. Um verdadeiro objeto de arte sobre rodas.','V12 6.0 biturbo AMG de 730 cv; 0 a 100 km/h em cerca de 3,3 s.',2012,370,'pagani_huayra.jpeg',NULL,NULL,18);
UNLOCK TABLES;

LOCK TABLES `feeds` WRITE;
INSERT INTO `feeds` VALUES
(1,'2026-01-01 12:00:00',1),
(2,'2026-01-02 12:00:00',2),
(3,'2026-01-03 12:00:00',3),
(4,'2026-01-04 12:00:00',4),
(5,'2026-01-05 12:00:00',5),
(6,'2026-01-06 12:00:00',6),
(7,'2026-01-07 12:00:00',7),
(8,'2026-01-08 12:00:00',8),
(9,'2026-01-09 12:00:00',9),
(10,'2026-01-10 12:00:00',10),
(11,'2026-01-11 12:00:00',11),
(12,'2026-01-12 12:00:00',12),
(13,'2026-01-13 12:00:00',13),
(14,'2026-01-14 12:00:00',14),
(15,'2026-01-15 12:00:00',15),
(16,'2026-01-16 12:00:00',16),
(17,'2026-01-17 12:00:00',17),
(18,'2026-01-18 12:00:00',18),
(19,'2026-01-19 12:00:00',19),
(20,'2026-01-20 12:00:00',20);
UNLOCK TABLES;

LOCK TABLES `comentarios` WRITE;
INSERT INTO `comentarios` VALUES
(1,'Um dos carros mais puros que já foram feitos. Sem controle de tração, só você e a máquina.',10,1,'Ana Souza','ana.souza@email.com','2026-02-11 10:40:00'),
(2,'O som do V8 biturbo é arrepiante. Perde ponto só pelo conforto, que é quase zero.',9,1,'Diego Martins','diego.martins@email.com','2026-03-03 21:55:00'),
(3,'Sonho de consumo desde criança. Para mim, o Ferrari definitivo.',10,1,'Carlos Andrade','carlos.andrade@s-car.com','2026-05-12 17:00:00'),
(4,'O design é inesquecível. Parece uma nave que pousou na rua.',9,2,'Bruno Lima','bruno.lima@email.com','2026-08-02 09:40:00'),
(5,'Lindo demais, mas a visibilidade traseira é um desafio de verdade.',8,2,'Elisa Ferreira','elisa.ferreira@email.com','2026-08-03 11:00:00'),
(6,'Tive o pôster dele no quarto. Ver ao vivo foi emocionante.',10,2,'Giovana Alves','giovana.alves@email.com','2026-03-02 21:55:00'),
(7,'Um clássico atemporal. Leve, direto e muito divertido de dirigir.',10,3,'Camila Rocha','camila.rocha@email.com','2026-02-08 18:55:00'),
(8,'O rabo de pato virou marca registrada. Valorização absurda nos leilões.',9,3,'Fábio Santos','fabio.santos@email.com','2026-02-19 17:40:00'),
(9,'Poucos carros antigos ainda entregam essa sensação de conexão com a estrada.',9,3,'Henrique Costa','henrique.costa@email.com','2026-04-08 08:55:00'),
(10,'Muscle car com alma de corrida. O ronco do V8 enche a alma.',9,4,'Bruno Lima','bruno.lima@email.com','2026-03-10 14:12:00'),
(11,'Bonito e raro, mas exige respeito nas curvas, a suspensão é do tempo antigo.',8,4,'Elisa Ferreira','elisa.ferreira@email.com','2026-04-19 12:55:00'),
(12,'As faixas de competição deixam o carro ainda mais icônico.',9,4,'Carlos Andrade','carlos.andrade@s-car.com','2026-05-04 17:55:00'),
(13,'Motor central por esse preço é revolucionário. Impressiona na pista e na cidade.',9,5,'Ana Souza','ana.souza@email.com','2026-03-12 09:55:00'),
(14,'Acelera como um supercarro e ainda é confortável. Excelente custo-benefício.',9,5,'Fábio Santos','fabio.santos@email.com','2026-05-19 08:55:00'),
(15,'O interior é bem moderno, mas os botões do console podiam ser mais simples.',8,5,'Camila Rocha','camila.rocha@email.com','2026-08-16 18:55:00'),
(16,'O motor 2JZ é lendário. Aguenta potência que nenhum outro aguenta.',10,6,'Diego Martins','diego.martins@email.com','2026-09-25 13:40:00'),
(17,'Imortalizado nos filmes e nos videogames. Um ícone da cultura jovem.',9,6,'Giovana Alves','giovana.alves@email.com','2026-04-12 12:12:00'),
(18,'Bonito, rápido e fácil de modificar. O que mais poderia pedir?',9,6,'Carlos Andrade','carlos.andrade@s-car.com','2026-03-23 20:12:00'),
(19,'Entrega números de carro de um milhão de dólares por muito menos.',9,7,'Bruno Lima','bruno.lima@email.com','2026-09-19 12:55:00'),
(20,'A tração integral dá muita confiança. O câmbio, porém, é meio barulhento.',8,7,'Henrique Costa','henrique.costa@email.com','2026-06-11 19:40:00'),
(21,'O apelido Godzilla é mais do que merecido. Domina as pistas.',9,7,'Elisa Ferreira','elisa.ferreira@email.com','2026-08-20 09:00:00'),
(22,'Um supercarro japonês que dá para usar no dia a dia sem dor de cabeça.',9,8,'Camila Rocha','camila.rocha@email.com','2026-04-06 20:25:00'),
(23,'A influência do Senna no acerto é nítida. A direção é perfeita.',10,8,'Fábio Santos','fabio.santos@email.com','2026-03-16 14:00:00'),
(24,'Não é o mais potente, mas a leveza e o equilíbrio compensam.',8,8,'Ana Souza','ana.souza@email.com','2026-07-25 16:55:00'),
(25,'Referência absoluta em esportivos compactos. Feito para curvas.',10,9,'Diego Martins','diego.martins@email.com','2026-09-11 19:25:00'),
(26,'Um clássico que ainda ensina muito sobre como um carro deve responder.',9,9,'Giovana Alves','giovana.alves@email.com','2026-03-19 20:40:00'),
(27,'Simples, leve e muito divertido. Os sedãs de hoje não têm essa pegada.',9,9,'Carlos Andrade','carlos.andrade@s-car.com','2026-09-27 09:25:00'),
(28,'As portas asa de gaivota são uma obra de engenharia e de design.',10,10,'Elisa Ferreira','elisa.ferreira@email.com','2026-02-23 18:00:00'),
(29,'Um carro à frente do seu tempo. A injeção direta era coisa de avião.',9,10,'Henrique Costa','henrique.costa@email.com','2026-09-24 19:25:00'),
(30,'Lindo, mas entrar e sair do carro é um exercício de ginástica.',8,10,'Bruno Lima','bruno.lima@email.com','2026-07-10 19:40:00'),
(31,'Mais de 1.000 cv num carro de rua. Mudou o que achávamos possível.',10,11,'Ana Souza','ana.souza@email.com','2026-04-01 15:25:00'),
(32,'A engenharia por trás do W16 é impressionante. Um marco da indústria.',9,11,'Fábio Santos','fabio.santos@email.com','2026-02-20 09:40:00'),
(33,'Fantástico, mas o custo de manutenção é de outro planeta.',8,11,'Camila Rocha','camila.rocha@email.com','2026-04-07 20:25:00'),
(34,'A posição de dirigir no centro é genial. Obra-prima de Gordon Murray.',10,12,'Giovana Alves','giovana.alves@email.com','2026-08-24 11:40:00'),
(35,'O motor BMW V12 e o revestimento de ouro no cofre: puro luxo técnico.',10,12,'Diego Martins','diego.martins@email.com','2026-04-28 15:00:00'),
(36,'Segue sendo referência de analógico mesmo décadas depois.',9,12,'Carlos Andrade','carlos.andrade@s-car.com','2026-06-15 14:55:00'),
(37,'Tração integral, motor central e som de V10. Receita perfeita.',9,13,'Bruno Lima','bruno.lima@email.com','2026-06-05 21:40:00'),
(38,'Dirigir no dia a dia é tranquilo, e na pista ele surpreende.',9,13,'Elisa Ferreira','elisa.ferreira@email.com','2026-08-23 14:25:00'),
(39,'Muito bonito e rápido. Só achei o espaço interno um pouco justo.',8,13,'Henrique Costa','henrique.costa@email.com','2026-04-08 10:00:00'),
(40,'Cada brasileiro tem uma história com o Fusca. Um verdadeiro patrimônio nacional.',10,14,'Ana Souza','ana.souza@email.com','2026-02-05 11:12:00'),
(41,'Não é rápido, mas é cheio de personalidade e muito fácil de consertar.',8,14,'Camila Rocha','camila.rocha@email.com','2026-04-16 21:55:00'),
(42,'Simples, resistente e simpático. O motor a ar tem um som inconfundível.',9,14,'Fábio Santos','fabio.santos@email.com','2026-04-09 12:00:00'),
(43,'Meu avô teve um e era a alegria da família.',10,14,'Carlos Andrade','carlos.andrade@s-car.com','2026-07-14 16:25:00'),
(44,'O primeiro esportivo de verdade que muita gente conheceu no Brasil.',9,15,'Diego Martins','diego.martins@email.com','2026-02-05 19:55:00'),
(45,'Pequeno, leve e muito esperto. Hoje é item de colecionador.',9,15,'Giovana Alves','giovana.alves@email.com','2026-08-15 22:55:00'),
(46,'Gostoso de dirigir, mas a segurança da época era bem básica.',8,15,'Bruno Lima','bruno.lima@email.com','2026-03-13 14:40:00'),
(47,'Louco do jeito certo. Foi feito para a arrancada e entrega.',10,16,'Elisa Ferreira','elisa.ferreira@email.com','2026-02-16 18:40:00'),
(48,'Impressionante em linha reta, mas pesado nas curvas.',8,16,'Henrique Costa','henrique.costa@email.com','2026-09-07 09:12:00'),
(49,'Empinar na largada é algo que eu nunca imaginei ver num carro de rua.',9,16,'Carlos Andrade','carlos.andrade@s-car.com','2026-02-06 09:25:00'),
(50,'Homenagem perfeita ao GT40. Moderno sem perder a alma clássica.',9,17,'Ana Souza','ana.souza@email.com','2026-04-04 08:55:00'),
(51,'O compressor e o ronco do V8 são viciantes. Lindíssimo de qualquer ângulo.',9,17,'Fábio Santos','fabio.santos@email.com','2026-02-18 09:25:00'),
(52,'Divertido e raro, só é meio apertado por dentro.',8,17,'Camila Rocha','camila.rocha@email.com','2026-08-03 21:12:00'),
(53,'Elegância pura. Impossível não lembrar do 007 ao ver esse carro.',10,18,'Bruno Lima','bruno.lima@email.com','2026-07-05 18:25:00'),
(54,'Um clássico britânico que une conforto, estilo e desempenho.',9,18,'Diego Martins','diego.martins@email.com','2026-03-20 13:40:00'),
(55,'Lindo de ver, mas dirigir exige cuidado com o jeito antigo.',8,18,'Carlos Andrade','carlos.andrade@s-car.com','2026-09-04 21:40:00'),
(56,'A aceleração é absurda e silenciosa. Parece que o carro dobra o espaço.',10,19,'Giovana Alves','giovana.alves@email.com','2026-03-16 15:25:00'),
(57,'Rapidíssimo, mas o volante em formato retangular não me conquistou.',8,19,'Elisa Ferreira','elisa.ferreira@email.com','2026-06-05 09:25:00'),
(58,'Mostra o futuro dos esportivos. Tecnologia impressionante.',9,19,'Henrique Costa','henrique.costa@email.com','2026-02-16 21:12:00'),
(59,'Cada detalhe parece joia. Uma verdadeira escultura de carbono.',10,20,'Camila Rocha','camila.rocha@email.com','2026-04-07 16:25:00'),
(60,'Sonoridade do V12 AMG e acabamento artesanal. Muito exclusivo.',9,20,'Fábio Santos','fabio.santos@email.com','2026-06-23 16:00:00'),
(61,'Um carro que se admira tanto parado quanto em movimento.',9,20,'Ana Souza','ana.souza@email.com','2026-06-21 21:00:00');
UNLOCK TABLES;

SET FOREIGN_KEY_CHECKS = 1;
