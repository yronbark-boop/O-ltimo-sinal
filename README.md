# O Último Sinal — protótipo Android (Godot 4)

Protótipo Android-first em Godot 4. O projeto inclui o apartamento inicial de Erick, câmera em terceira pessoa, movimentação móvel, interação com objetos e uma sequência cinematográfica de sonho com Helena.

## Abrir
1. Instale Godot 4.3 ou superior.
2. Importe este repositório como projeto existente.
3. Abra `project.godot` e execute `scenes/main.tscn`.

## Estado atual
O apartamento recebeu uma primeira camada de apresentação: iluminação ajustada, oclusão ambiente, acabamentos, cortinas, detalhes de cozinha e banheiro, piso com juntas e objetos decorativos. A abertura contém um sonho 3D estilizado com uma silhueta distante de Helena, câmera em aproximação, falas em texto e transição para o apartamento.

Erick já não usa a cápsula como representação visual do corpo: o personagem foi substituído por uma primeira montagem humanoide articulada, feita com meshes procedurais (cabeça, cabelo, tronco, braços, mãos, pernas e calçados), com balanço procedural de braços e pernas durante a caminhada. Esta é uma base inicial estilizada, não um modelo humano realista nem um rig/asset final.

## Limitações importantes
- O apartamento e o personagem ainda precisam de inspeção visual e refinamento dentro do Godot.
- A silhueta de Helena é provisória; ela ainda não tem modelo final.
- Os diálogos estão em texto/legendas; não há dublagem implementada.
- A validação automatizada do GitHub Actions confirma importação/análise e inicialização headless da cena principal. Ela não comprova qualidade visual, jogabilidade completa, desempenho em celular ou exportação Android.
- Ainda não há APK gerado nem teste em dispositivo Android.

## Controles
- Botões direcionais na tela: movimentação.
- INTERAGIR: interagir com os objetos disponíveis.
- No editor/PC, o script também aceita as ações `move_left/right/forward/back` quando configuradas no Input Map.

## Próximos passos
- Inspecionar visualmente personagem, apartamento, câmera e colisões no Godot.
- Refinar o modelo e as animações de Erick.
- Substituir a silhueta de Helena por um modelo apropriado e adicionar áudio/dublagem.
- Testar em dispositivo Android, ajustar desempenho e configurar a exportação.
- Gerar e verificar o APK somente após essas etapas.
