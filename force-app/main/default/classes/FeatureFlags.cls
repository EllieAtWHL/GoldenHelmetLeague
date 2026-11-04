/**
 * Single place feature flags are read from, backed by the Feature_Flags__c
 * hierarchy custom setting. See GHL-44 in Jira.
 *
 * Feature_Flags__c.getInstance() resolves the running user's values in
 * hierarchy order - User, then Profile, then Org Default - and falls back
 * to the field defaults (all off) if none of those exist. That gives a
 * rollout path without any code changes:
 *
 *  - Pilot: add a Feature_Flags__c record for one user with the flag on.
 *  - Global: turn the flag on in the Org Default record.
 *  - Kill switch: turn it off in the Org Default (and remove any user or
 *    profile overrides, since those win over the Org Default).
 *
 * Always check flags here rather than reading Feature_Flags__c directly,
 * so a flag that's retired later only needs removing in one place.
 */
public with sharing class FeatureFlags {
  @AuraEnabled(cacheable=true)
  public static Boolean isAuctionDraftEnabled() {
    // Checkbox fields are never null on a saved record, but getInstance()
    // can return an unsaved default instance - so compare rather than
    // returning the field as-is.
    return Feature_Flags__c.getInstance().Auction_Draft_Enabled__c == true;
  }
}
