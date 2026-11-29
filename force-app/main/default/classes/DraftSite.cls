/**
 * Finds the URL of this org's draft board Experience site, so the Open
 * Board button works in any org rather than being hardcoded to the real
 * league's site. See GHL-45 in Jira.
 *
 * Which site: Draft_Settings__c.Draft_Site_Name__c if it's set, otherwise
 * the org's only live Experience site. With no live site, or several and
 * no name set, it throws a client-facing error explaining what to set up.
 *
 * The Network query is dynamic on purpose: the Network sObject only exists
 * once Digital Experiences is enabled, and the README has you deploy this
 * repo before doing that. A static [SELECT ... FROM Network] would stop the
 * whole deploy compiling on a fresh org.
 */
public with sharing class DraftSite {
  @TestVisible
  private class LiveSite {
    public String name;
    public String loginUrl;

    public LiveSite(String name, String loginUrl) {
      this.name = name;
      this.loginUrl = loginUrl;
    }
  }

  // Experience sites can't be created in Apex tests, so tests set this
  // instead of relying on whatever sites the org happens to have.
  @TestVisible
  private static List<LiveSite> testLiveSites;

  @AuraEnabled(cacheable=true)
  public static String getDraftBoardUrl() {
    Logger.setScenario('Finding Draft Site');
    List<LiveSite> sites = liveSites();
    String siteName = Draft_Settings__c.getOrgDefaults().Draft_Site_Name__c;

    if (String.isNotBlank(siteName)) {
      for (LiveSite site : sites) {
        if (site.name.equalsIgnoreCase(siteName.trim())) {
          return siteUrl(site.loginUrl);
        }
      }
      throw AuraExceptionHelper.logAndBuild(
        'Draft_Site_Name__c "' + siteName + '" matches no live site',
        'There is no live Experience site called "' +
          siteName +
          '". Check Draft Site Name in the Draft Settings custom setting.'
      );
    }

    if (sites.size() == 1) {
      return siteUrl(sites[0].loginUrl);
    }
    if (sites.isEmpty()) {
      throw AuraExceptionHelper.logAndBuild(
        'No live Experience site found for the draft board',
        'This org has no live Experience site for the draft board yet. ' +
        'See "Create Experience Site" in the README.'
      );
    }
    throw AuraExceptionHelper.logAndBuild(
      sites.size() + ' live Experience sites found and no Draft_Site_Name__c',
      'This org has more than one live Experience site. Set Draft Site ' +
      'Name in the Draft Settings custom setting to choose the draft board.'
    );
  }

  private static List<LiveSite> liveSites() {
    if (testLiveSites != null) {
      return testLiveSites;
    }
    List<LiveSite> sites = new List<LiveSite>();
    List<SObject> networks;
    try {
      networks = Database.query(
        'SELECT Id, Name FROM Network WHERE Status = \'Live\''
      );
    } catch (QueryException e) {
      // Digital Experiences isn't enabled, so there's no Network sObject.
      return sites;
    }
    for (SObject network : networks) {
      sites.add(
        new LiveSite(
          (String) network.get('Name'),
          // System.Network, not Network: once Digital Experiences is enabled
          // "Network" alone could also mean the sObject.
          System.Network.getLoginUrl((Id) network.get('Id'))
        )
      );
    }
    return sites;
  }

  /**
   * The site's home page, from its login page URL - e.g.
   * https://x.my.site.com/draft/s/login becomes https://x.my.site.com/draft.
   * Aura sites put pages under /s/; LWR sites don't.
   */
  @TestVisible
  private static String siteUrl(String loginUrl) {
    return loginUrl.removeEnd('/login').removeEnd('/s');
  }
}
