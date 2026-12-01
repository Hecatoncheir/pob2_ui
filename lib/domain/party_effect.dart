enum PartyEffect {
  memberStats('PartyMemberStats'),
  aura('Aura'),
  curse('Curse'),
  warcry('Warcry Skills'),
  link('Link Skills'),
  enemyConditions('EnemyConditions'),
  enemyModifiers('EnemyMods');

  const PartyEffect(this.xmlName);
  final String xmlName;
}
