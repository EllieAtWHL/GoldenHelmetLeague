public with sharing class LeagueSetup {
  @AuraEnabled(cacheable=true)
  public static MFL__c getSettings() {
    Logger.setScenario('Retrieving MFL Settings');
    try {
      return MFL__c.getOrgDefaults();
    } catch (Exception e) {
      throw AuraExceptionHelper.logAndBuild('Error retrieving MFL settings', e);
    }
  }

  @AuraEnabled
  public static void saveSettings(MFL__c settings) {
    Logger.setScenario('Saving MFL Settings');
    try {
      upsert settings;
    } catch (Exception e) {
      throw AuraExceptionHelper.logAndBuild('Error saving MFL settings', e);
    }
  }

  @AuraEnabled(cacheable=true)
  public static Draft_Settings__c getDraftSettings() {
    Logger.setScenario('Retrieving Draft Settings');
    try {
      return Draft_Settings__c.getOrgDefaults();
    } catch (Exception e) {
      throw AuraExceptionHelper.logAndBuild(
        'Error retrieving draft settings',
        e
      );
    }
  }

  @AuraEnabled
  public static void saveDraftSettings(Draft_Settings__c settings) {
    Logger.setScenario('Saving Draft Settings');
    // Checked outside the try so the catch below doesn't re-wrap it.
    if (
      settings.Draft_Type__c == 'auction' &&
      !FeatureFlags.isAuctionDraftEnabled()
    ) {
      throw AuraExceptionHelper.logAndBuild(
        'Auction draft type rejected: Auction_Draft_Enabled__c is off for ' +
        UserInfo.getUserName(),
        'Auction drafts are not enabled for you yet.'
      );
    }
    try {
      upsert settings;
    } catch (Exception e) {
      throw AuraExceptionHelper.logAndBuild('Error saving draft settings', e);
    }
  }

  @AuraEnabled
  public static void resetDraft() {
    Logger.setScenario('Resetting Draft');
    try {
      List<Pick__c> allPicks = [SELECT Id FROM Pick__c];
      delete allPicks;
      Logger.info('Deleted ' + allPicks.size() + ' picks');
      Logger.saveLog();

      DraftUpdated__e event = new DraftUpdated__e();
      EventBus.publish(event);
    } catch (Exception e) {
      throw AuraExceptionHelper.logAndBuild('Error resetting draft', e);
    }
  }

  public static Boolean isSnakeDraft() {
    return getDraftSettings().Draft_Type__c == 'snake';
  }
}
