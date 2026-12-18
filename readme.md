# Agenda WOKE
Você já viu um canal de reaçã de direita, como Central, Nomad404, Tragicomico ou Um Cara qUaLqUeR, e ao ouvir o termo "agenda woke" sempre teve vontade de ter uma agenda dessa marca?

**Agora você pode ter uma!**

Contemplem: **Agenda WOKE (Weekly Organizer Keeper by Estados)!**

Inicialmente um projeto privado meu, mas disponível no Github pra conseguir hospedar e baixar o PWA no celular, além de permitir a sincronização. Sim, é vibe codado, pelo saudoso CRAUDEEEEEEEE, por que daria muito trabalho de fazer sozinho algo que gostaria de fazer para 2027. Queria aproveitar os ensinamentos que tive nas matérias de Engenharia de Prompt e Desenvolvimento Front-end no meu curso de Ciencias da Computação.

## Motivação da criação
Queria quer algo mais a minha cara, mesmo que criatividade não seja o forte do vibe code, onde podesse colocar uma imagem por mês assim como faço nos meus calendarios fisicos. As agendas convencionais não permite custumização, é isso foi o suficiente pra criar a agenda virtual propria.

Se por ventura o projeto tomar outra proporções e sair de algo pessoal meu, eu pretendo sim refazer com o dedo humano maior.

## Teu calendário, tuas regras
Adiciona imagens de seu gosto, faça suas anotações e sinta-se a vontade! Aqui é você que manda! Se a demanda crescer é possivel que eu adicione mais ferramentas que deixe o calendario ainda mais customizável, mas não deixe as limitações falarem mais alto!

![](<prints/print1.png>)

E Agora uma novidade, você pode adicionar gifs nas capas mensais. E para não se preocupar com as limitações de 5mb do Localstorage, os dados da imagens foram pro supabase, liberando mais espaços pra anotações.

O sistema de anotações presentes é inspirado na matriz de eisenhower, só que simplificado:
- Prioridade Maxima: Atividades que merecem o maximo de sua atenção e que não podem ser adiadas. Proximo do Importante e Urgente
- Merece Atenção: Atividades que merecem uma atenção especial, mas que a urgencia não é tão grande. Proximo do Importante mas não urgente.
- Negociavel: Atividades que devem ser feitas, mas que por hora não são tão relevantes assim. Proximo do Urgente mas não importe e Nem Urgente Nem importante

![](<prints/print2.png>)

## Sincronização
Mesmo ainda não ter tido a matéria de Back end, terei no  1° semestre de 2027, fiz questão de implementar um sistema de sincronização nesse update recente, também vibe codado. A sincronização é feita por meio do supabase, ou seja é um back end também pré pronto, e não feito inteiramente por mim. A ideia é não precisar toda hora usando o .json (sem duval) e transferir o arquivo pra outro lugar.

## Quem lacra, lucra mais!
Quem relembrar tempos antigos onde supostamente eram mais simples, ou ate mesmo deixar o recado pra você do futuro sobre o WOKE ou a sua vida? Introduzindo a capsula do tempo, você bota suas notas, suas imagem ou se preferir uma anotação em pdf, e faça uma lacração nela para você abrir apenas na hora certa! 

Alias quem sabe você possa vender depois suas anotações do passado, afinal lacrados valem mais!

Funciona assim: você anota ou insere arquivos na capsula e lacra ela ate determinada data. Com isso exibira um temporizador para abrir, e você só pode abrir após o temporizador zerar

![](<prints/print3.png>)

Agora se você esquecer da sua capsula quando a hora chegar, não se preocupe, terá um pop up te lembrando que você tem uma capsula do tempo que pode ser aberta e pergunta se você quer abrir agora:

![](<prints/print4.png>)

E ao abrir você vira aquilo que você colocou. No meu teste, notei que as imagens demorou pra aparecer, então se não aparecer na hora tenha um pouco de paciencia...

![](<prints/print5.png>)

O Lobão por algum motivo aparece 2 vezes, talvez pq fiz o L de Lobão 2 vezes.
