alter table lessons rename column body_md to body_html;
insert into disciplines(slug,name,sort,cover_path,status) values('matematica','Matemática',0,'/img/mat.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Álgebra',0,'publicado' from disciplines where slug='matematica';
insert into modules(discipline_id,title,sort,status) select id,'Geometria',1,'publicado' from disciplines where slug='matematica';
insert into modules(discipline_id,title,sort,status) select id,'Funções',2,'publicado' from disciplines where slug='matematica';
insert into modules(discipline_id,title,sort,status) select id,'Trigonometria',3,'publicado' from disciplines where slug='matematica';
insert into modules(discipline_id,title,sort,status) select id,'Estatística',4,'publicado' from disciplines where slug='matematica';
insert into disciplines(slug,name,sort,cover_path,status) values('portugues','Português',1,'/img/por.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Interpretação de texto',0,'publicado' from disciplines where slug='portugues';
insert into modules(discipline_id,title,sort,status) select id,'Gramática',1,'publicado' from disciplines where slug='portugues';
insert into modules(discipline_id,title,sort,status) select id,'Morfologia e sintaxe',2,'publicado' from disciplines where slug='portugues';
insert into modules(discipline_id,title,sort,status) select id,'Literatura brasileira',3,'publicado' from disciplines where slug='portugues';
insert into modules(discipline_id,title,sort,status) select id,'Semântica e figuras de linguagem',4,'publicado' from disciplines where slug='portugues';
insert into disciplines(slug,name,sort,cover_path,status) values('redacao','Redação',2,'/img/red.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Fundamentos da Redação',0,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Introdução e tese',1,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Desenvolvimento e argumentação',2,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Conclusão',3,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Coesão e coerência',4,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Repertório sociocultural',5,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Temas sociais e repertórios por assunto',6,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Erros que prejudicam uma redação',7,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Redação para ENEM e vestibulares',8,'publicado' from disciplines where slug='redacao';
insert into modules(discipline_id,title,sort,status) select id,'Prática de Redação',9,'publicado' from disciplines where slug='redacao';
insert into disciplines(slug,name,sort,cover_path,status) values('historia','História',3,'/img/his.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Antiguidade',0,'publicado' from disciplines where slug='historia';
insert into modules(discipline_id,title,sort,status) select id,'Idade Média e Moderna',1,'publicado' from disciplines where slug='historia';
insert into modules(discipline_id,title,sort,status) select id,'Brasil Colônia e Império',2,'publicado' from disciplines where slug='historia';
insert into modules(discipline_id,title,sort,status) select id,'Brasil República',3,'publicado' from disciplines where slug='historia';
insert into modules(discipline_id,title,sort,status) select id,'História Contemporânea',4,'publicado' from disciplines where slug='historia';
insert into disciplines(slug,name,sort,cover_path,status) values('geografia','Geografia',4,'/img/geo.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Cartografia',0,'publicado' from disciplines where slug='geografia';
insert into modules(discipline_id,title,sort,status) select id,'Geografia física',1,'publicado' from disciplines where slug='geografia';
insert into modules(discipline_id,title,sort,status) select id,'Geografia humana',2,'publicado' from disciplines where slug='geografia';
insert into modules(discipline_id,title,sort,status) select id,'Geopolítica',3,'publicado' from disciplines where slug='geografia';
insert into modules(discipline_id,title,sort,status) select id,'Meio ambiente',4,'publicado' from disciplines where slug='geografia';
insert into disciplines(slug,name,sort,cover_path,status) values('biologia','Biologia',5,'/img/bio.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Citologia',0,'publicado' from disciplines where slug='biologia';
insert into modules(discipline_id,title,sort,status) select id,'Genética',1,'publicado' from disciplines where slug='biologia';
insert into modules(discipline_id,title,sort,status) select id,'Ecologia',2,'publicado' from disciplines where slug='biologia';
insert into modules(discipline_id,title,sort,status) select id,'Fisiologia humana',3,'publicado' from disciplines where slug='biologia';
insert into modules(discipline_id,title,sort,status) select id,'Evolução',4,'publicado' from disciplines where slug='biologia';
insert into disciplines(slug,name,sort,cover_path,status) values('fisica','Física',6,'/img/fis.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Cinemática',0,'publicado' from disciplines where slug='fisica';
insert into modules(discipline_id,title,sort,status) select id,'Dinâmica',1,'publicado' from disciplines where slug='fisica';
insert into modules(discipline_id,title,sort,status) select id,'Energia',2,'publicado' from disciplines where slug='fisica';
insert into modules(discipline_id,title,sort,status) select id,'Ondulatória',3,'publicado' from disciplines where slug='fisica';
insert into modules(discipline_id,title,sort,status) select id,'Eletricidade',4,'publicado' from disciplines where slug='fisica';
insert into disciplines(slug,name,sort,cover_path,status) values('quimica','Química',7,'/img/qui.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Estrutura atômica',0,'publicado' from disciplines where slug='quimica';
insert into modules(discipline_id,title,sort,status) select id,'Ligações químicas',1,'publicado' from disciplines where slug='quimica';
insert into modules(discipline_id,title,sort,status) select id,'Funções orgânicas',2,'publicado' from disciplines where slug='quimica';
insert into modules(discipline_id,title,sort,status) select id,'Estequiometria',3,'publicado' from disciplines where slug='quimica';
insert into modules(discipline_id,title,sort,status) select id,'Soluções',4,'publicado' from disciplines where slug='quimica';
insert into disciplines(slug,name,sort,cover_path,status) values('ingles','Inglês',8,'/img/ing.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Grammar essentials',0,'publicado' from disciplines where slug='ingles';
insert into modules(discipline_id,title,sort,status) select id,'Vocabulary',1,'publicado' from disciplines where slug='ingles';
insert into modules(discipline_id,title,sort,status) select id,'Reading strategies',2,'publicado' from disciplines where slug='ingles';
insert into modules(discipline_id,title,sort,status) select id,'Verb tenses',3,'publicado' from disciplines where slug='ingles';
insert into disciplines(slug,name,sort,cover_path,status) values('espanhol','Espanhol',9,'/img/esp.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Gramática básica',0,'publicado' from disciplines where slug='espanhol';
insert into modules(discipline_id,title,sort,status) select id,'Vocabulário',1,'publicado' from disciplines where slug='espanhol';
insert into modules(discipline_id,title,sort,status) select id,'Leitura e interpretação',2,'publicado' from disciplines where slug='espanhol';
insert into modules(discipline_id,title,sort,status) select id,'Falsos cognatos',3,'publicado' from disciplines where slug='espanhol';
insert into disciplines(slug,name,sort,cover_path,status) values('artes','Artes',10,'/img/art.jpg','publicado');
insert into modules(discipline_id,title,sort,status) select id,'Linguagens visuais',0,'publicado' from disciplines where slug='artes';
insert into modules(discipline_id,title,sort,status) select id,'Arte brasileira',1,'publicado' from disciplines where slug='artes';
insert into modules(discipline_id,title,sort,status) select id,'Movimentos artísticos',2,'publicado' from disciplines where slug='artes';
insert into modules(discipline_id,title,sort,status) select id,'Arte contemporânea',3,'publicado' from disciplines where slug='artes';
insert into lessons(module_id,slug,title,body_html,reading_min,sort,status)
select m.id,'texto-dissertativo-argumentativo','Texto dissertativo-argumentativo',$body$<span class="meta">Redação · Fundamentos da Redação · 8 min de leitura</span><h1>Texto dissertativo-argumentativo</h1>
<div class="obj"><b>Ao final desta aula, você será capaz de</b><ul><li>Explicar o que caracteriza um texto dissertativo-argumentativo.</li><li>Diferenciar tema, recorte e tese.</li><li>Identificar a estrutura básica de uma redação.</li></ul></div>
<p>Quando alguém pede que você “defenda um ponto de vista”, está pedindo exatamente isto: um texto em que você apresenta uma posição sobre um problema e a sustenta com razões. É o gênero cobrado na redação do ENEM e em muitos vestibulares.</p>
<h3>Dissertar e argumentar</h3>
<p>Dissertar é expor e explicar uma ideia. Argumentar é defendê-la, tentando convencer o leitor. Na prática, os dois andam juntos: você escolhe uma posição (a tese) e a desenvolve com causas, consequências, exemplos e comparações.</p>
<h3>Tema e recorte</h3>
<p>O tema é o assunto amplo da proposta, como “o uso do celular na escola”. O recorte é a parte específica que a proposta pede que você discuta. Escrever sobre o assunto em geral, ignorando o recorte, é a causa mais comum de perda de nota por tangenciamento.</p>
<h3>A estrutura básica</h3>
<p>Uma redação costuma ter quatro parágrafos: introdução (contexto, tema e tese), dois de desenvolvimento (um argumento aprofundado em cada) e conclusão (retomada da tese e proposta de intervenção, quando a prova exigir). Os módulos seguintes detalham cada parte.</p>
<h3>Erros comuns</h3>
<p>Copiar trechos dos textos motivadores, usar a primeira pessoa sem necessidade, defender duas teses opostas e deixar a tese vaga demais.</p>
<div class="ex"><b>Exercício 1 · fundamental</b><p>Qual item apresenta uma tese, e não apenas um tema?</p>
<label><input type="radio" name="e1"> A violência nas escolas brasileiras</label>
<label><input type="radio" name="e1"> A violência escolar persiste porque falta diálogo entre família e escola</label>
<label><input type="radio" name="e1"> Escolas e violência</label>
<details><summary>Ver gabarito comentado</summary><p>A segunda alternativa. Ela afirma uma posição e já indica uma causa. As outras apenas nomeiam o assunto, sem dizer o que se defende sobre ele.</p></details></div>
<p class="mu" style="font-family:Inter;font-size:13px">Material em rascunho, aguardando revisão do administrador.</p>
$body$,8,0,'publicado'
from modules m join disciplines d on d.id=m.discipline_id where d.slug='redacao' and m.sort=0;
