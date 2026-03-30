# Cenário

Sua organização está construindo uma nova plataforma de microsserviços que exige controles de segurança e segmentação de rede. A plataforma precisa lidar com dados sensíveis e fornecer APIs tanto para serviços voltados ao público quanto para processamento interno. Os requisitos de negócio incluem:

- APIs públicas para serviços voltados ao cliente
- APIs privadas verdadeiramente isoladas para processamento de dados sensíveis
- Segurança que impeça acesso não autorizado a dados sensíveis
- Escalabilidade para lidar com volumes crescentes de requisições
- Conformidade com boas práticas de segurança

# Objetivo

Construir uma infraestrutura AWS bem estruturada, escalável e de fácil manutenção usando Terraform, implementando um ambiente seguro de três camadas (pública, privada e isolada). A solução deve demonstrar controles de segurança adequados, segmentação de rede e boas práticas. Existem 2 tipos de camadas (sub-redes) "Privadas": uma com capacidade de saída para a internet (Private) e outra verdadeiramente isolada, sem saída para a internet (Isolated).

Observação: você deve construir apenas a infraestrutura; o código real da aplicação não é necessário, assim como um pipeline de deploy. Foque na criação de uma infraestrutura segura que suporte o fluxo da aplicação. Se não conseguir concluir toda a tarefa, garanta ao menos que o README explique o que você teria feito.

# Infraestrutura a Construir

Você precisa criar um ambiente AWS seguro com as seguintes camadas simplificadas:

## Camadas a Implementar

- Sub-rede Pública: contém apenas um NAT Gateway
- Sub-rede Privada: contém uma função Lambda
  - Saída para a internet via NAT Gateway
- Sub-rede Privada Isolada
  - Função Lambda privada que processa dados sensíveis e os armazena no S3
  - API Gateway privado com controles de acesso rigorosos

# Principais Serviços AWS a Implantar com Terraform

- VPC com segmentação adequada de sub-redes (Pública, Privada e Isolada)
- API Gateway (Público e Privado)
- Funções Lambda com papéis IAM
- S3 para armazenamento de dados com criptografia
- AWS WAF para proteção
- NAT Gateway para saída controlada à internet
- Endpoints de VPC para serviços AWS

# Fluxo da Aplicação

A infraestrutura deve suportar o seguinte fluxo:

1. Requisição do cliente → API Gateway pública
2. API Gateway pública → Função Lambda (sub-rede privada com saída)
3. Função Lambda da sub-rede privada → Função Lambda da sub-rede isolada (via API Gateway privado)
4. Função Lambda da sub-rede isolada → Bucket S3 (armazena os dados processados)
5. Função Lambda da sub-rede isolada → Função Lambda da sub-rede privada (retorna o resultado)
6. Função Lambda da sub-rede privada → Cliente (retorna dados não sensíveis)

# Expectativa de Tempo

2 a 3 horas: não se espera que você construa um sistema de produção completo. Foque em estabelecer bases arquiteturais sólidas e demonstrar decisões bem pensadas sobre segurança e infraestrutura.

# O Que Está Sendo Avaliado

- Qualidade do código Terraform: clareza, estrutura, manutenibilidade e boas práticas
- Implementação de segurança: segmentação de rede adequada, políticas IAM e criptografia
- Decisões arquiteturais: separação de responsabilidades, extensibilidade e considerações de escalabilidade
- Boas práticas AWS: uso adequado dos serviços AWS, controles de segurança e monitoramento
- Comunicação: raciocínio claro, especialmente sobre trade-offs e partes incompletas
- Uso de ferramentas de IA: como você usou IA para te auxiliar e seu critério ao aplicar o resultado

# Entregáveis Esperados

Em um repositório GitHub:

## Infraestrutura como Código com Terraform

- A IaC (Terraform) implementa a arquitetura de duas camadas
- Garanta uma estrutura modular
- Gerenciamento adequado de estado e configuração de backend

## README

- Visão geral da arquitetura e suas escolhas técnicas
- Como a IA te auxiliou no processo
- Documentação de como a solução poderia ser melhorada com mais tempo
