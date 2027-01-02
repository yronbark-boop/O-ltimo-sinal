# O Último Sinal — Roteiro de evolução visual

Este roteiro organiza a evolução gráfica do jogo em etapas. As porcentagens são metas de desenvolvimento, não medições automáticas de qualidade nem indicação de que a etapa já foi concluída.

## Etapa 40% — Base visual
- Estrutura do apartamento e leitura clara dos ambientes.
- Materiais básicos por superfície.
- Iluminação inicial e composição da câmera.
- Controles móveis funcionais como prioridade de plataforma.

## Etapa 60% — Cenários e materiais
- Refinar os modelos 3D do apartamento e dos objetos.
- Melhorar texturas, escala e diferenciação entre madeira, tecido, gesso, pedra, concreto, azulejo, papel e cerâmica.
- Refinar iluminação, sombras e pontos de luz sem exceder o orçamento de desempenho mobile.
- Revisar a colocação dos objetos e a coerência visual de cada cômodo.

## Etapa 90% — Acabamento cinematográfico
- Substituir o personagem procedural por personagem 3D com esqueleto e pesos de pele adequados.
- Integrar animações mais naturais para caminhar, correr, parar, virar e interagir.
- Implementar IK/encaixe das mãos para objetos e portas, com poses específicas por categoria de objeto.
- Implementar física de roupa: camisa e jaqueta devem balançar e reagir naturalmente ao caminhar, correr, virar, parar, saltar e ao vento; mangas, bainha e partes soltas devem acompanhar o movimento do corpo sem atravessar o personagem.
- Usar simulação de tecido ou bones secundários/ossos dinâmicos conforme o custo de desempenho; limitar e estabilizar a simulação para Android.
- Fazer o tecido responder à aceleração e à inércia: ao frear ou mudar de direção, a roupa deve continuar o movimento por um instante e depois assentar.
- Configurar colisões simples entre roupa, tronco, braços e pernas para reduzir atravessamentos, especialmente nas axilas, cintura e cotovelos.
- Diferenciar o comportamento dos materiais: a camiseta deve ser leve e flexível; a jaqueta deve ser mais estruturada, com balanço menor e mais pesado.
- Criar deformação discreta nas dobras e nas áreas de tensão, como cotovelos, ombros e cintura, sem exagerar nem deformar o corpo.
- Sincronizar a roupa com as animações de interação: inclinar-se, agachar, abrir portas, pegar objetos e apoiar as mãos devem produzir movimentos coerentes.
- Usar níveis de detalhe da física: simulação completa quando o personagem estiver perto da câmera, simplificada à distância e desativada quando não for perceptível.
- Evitar tremores e explosões da simulação com limites de movimento, amortecimento e recuperação gradual para a pose de repouso.
- Adicionar resposta à chuva: o tecido pode escurecer gradualmente, ganhar brilho sutil e ficar visualmente mais pesado; a mudança deve ser gradual e reversível quando secar.
- Fazer pequenas partes soltas, como a barra da camiseta e as pontas da jaqueta, reagirem de modo diferente conforme o material e a intensidade do movimento.
- Evitar que a roupa atravesse móveis e portas durante aproximações e interações; priorizar colisões estáveis nas áreas mais visíveis.
- Criar transições suaves entre estados de roupa em repouso, caminhada, corrida, agachamento e interação, sem mudanças bruscas entre animações.
- Preservar a silhueta e o caimento da roupa: a simulação não deve esticar o tecido de forma irreal nem alterar permanentemente o formato do corpo.
- Prever uma opção de qualidade gráfica para a física do tecido, com níveis reduzido, equilibrado e alto, mantendo uma aparência coerente em aparelhos Android diferentes.
- Testar cada conjunto de roupa em movimentos e ângulos variados, incluindo câmera próxima, para identificar atravessamentos, tremores e deformações visíveis.
- Melhorar cabelo e roupa com movimento controlado e adequado ao Android.
- Refinar composição, iluminação e efeitos de ambiente sem prejudicar a legibilidade.

## Etapa 100% — Polimento e otimização
- Unificar a direção de arte entre personagem, apartamento, objetos e interface.
- Corrigir clipping, interseções, colisões e inconsistências de animação.
- Otimizar malhas, materiais, texturas, luzes e efeitos para dispositivos Android.
- Validar em aparelho real: desempenho, temperatura, controles, legibilidade e estabilidade.
- Só marcar como concluído após inspeção visual e testes reais; não considerar código salvo como prova de funcionamento.

## Estado atual
As melhorias anteriores de cenário, materiais, objetos e controles estão no repositório, mas ainda precisam de validação no Godot e em Android. As etapas 60%, 90% e 100% permanecem metas, não concluídas. Não há APK validado registrado neste roteiro.
