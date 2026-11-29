// Mapa de ícones disponíveis para categorias, metas e botões.
// Os ícones são guardados na base de dados pelo nome (texto).
import 'package:material_ui/material_ui.dart';

import '../theme/phosphor.dart';

const Map<String, IconData> icones = {
  'casa': PhosphorIconsFill.house,
  'transporte': PhosphorIconsRegular.bus,
  'comida': PhosphorIconsRegular.forkKnife,
  'internet': PhosphorIconsRegular.wifiHigh,
  'lazer': PhosphorIconsRegular.gameController,
  'roupa': PhosphorIconsRegular.tShirt,
  'escola': PhosphorIconsRegular.graduationCap,
  'outros': PhosphorIconsRegular.squaresFour,
  'pao': PhosphorIconsRegular.bread,
  'bebida': PhosphorIconsRegular.beerBottle,
  'saude': PhosphorIconsRegular.firstAidKit,
  'telefone': PhosphorIconsRegular.deviceMobile,
  'presente': PhosphorIconsRegular.gift,
  'compras': PhosphorIconsRegular.shoppingBag,
  'energia': PhosphorIconsRegular.lightning,
  'agua': PhosphorIconsRegular.drop,
  'trabalho': PhosphorIconsRegular.briefcase,
  'portatil': PhosphorIconsRegular.laptop,
  'viagem': PhosphorIconsRegular.airplane,
  'estrela': PhosphorIconsRegular.star,
  'cofre': PhosphorIconsRegular.piggyBank,
  'moto': PhosphorIconsRegular.motorcycle,
  'cabelo': PhosphorIconsRegular.scissors,
  'musica': PhosphorIconsRegular.headphones,
  'emergencia': PhosphorIconsRegular.firstAidKit,
};

IconData icone(String? nome) => icones[nome] ?? PhosphorIconsRegular.squaresFour;
