@IsTest(testFor='ApexClass:DraftSite')
public class DraftSiteTest {
  private static final String DRAFT_LOGIN = 'https://ghl.my.site.com/draft/s/login';
  private static final String OTHER_LOGIN = 'https://ghl.my.site.com/other/s/login';

  private static void setSites(List<DraftSite.LiveSite> sites) {
    DraftSite.testLiveSites = sites;
  }

  private static void setSiteName(String siteName) {
    insert new Draft_Settings__c(Draft_Site_Name__c = siteName);
  }

  private static String getDraftBoardUrlError() {
    try {
      DraftSite.getDraftBoardUrl();
    } catch (AuraHandledException e) {
      return e.getMessage();
    }
    Assert.fail('Expected an AuraHandledException');
    return null;
  }

  @IsTest
  static void getDraftBoardUrl_OneLiveSite_ReturnsItsUrl() {
    setSites(
      new List<DraftSite.LiveSite>{
        new DraftSite.LiveSite('Golden Helmet Draft', DRAFT_LOGIN)
      }
    );

    Test.startTest();
    String result = DraftSite.getDraftBoardUrl();
    Test.stopTest();

    Assert.areEqual('https://ghl.my.site.com/draft', result);
  }

  @IsTest
  static void getDraftBoardUrl_NoLiveSites_ThrowsSetupMessage() {
    setSites(new List<DraftSite.LiveSite>());

    Test.startTest();
    String message = getDraftBoardUrlError();
    Test.stopTest();

    Assert.isTrue(message.contains('no live Experience site'), message);
  }

  @IsTest
  static void getDraftBoardUrl_SeveralSitesNoName_ThrowsChooseMessage() {
    setSites(
      new List<DraftSite.LiveSite>{
        new DraftSite.LiveSite('Golden Helmet Draft', DRAFT_LOGIN),
        new DraftSite.LiveSite('Other', OTHER_LOGIN)
      }
    );

    Test.startTest();
    String message = getDraftBoardUrlError();
    Test.stopTest();

    Assert.isTrue(message.contains('more than one'), message);
  }

  @IsTest
  static void getDraftBoardUrl_SeveralSitesWithName_ReturnsNamedSite() {
    setSites(
      new List<DraftSite.LiveSite>{
        new DraftSite.LiveSite('Other', OTHER_LOGIN),
        new DraftSite.LiveSite('Golden Helmet Draft', DRAFT_LOGIN)
      }
    );
    setSiteName('  golden helmet draft ');

    Test.startTest();
    String result = DraftSite.getDraftBoardUrl();
    Test.stopTest();

    Assert.areEqual(
      'https://ghl.my.site.com/draft',
      result,
      'Name match should ignore case and surrounding spaces'
    );
  }

  @IsTest
  static void getDraftBoardUrl_NameMatchesNoSite_ThrowsNameMessage() {
    setSites(
      new List<DraftSite.LiveSite>{
        new DraftSite.LiveSite('Golden Helmet Draft', DRAFT_LOGIN)
      }
    );
    setSiteName('Typo Site');

    Test.startTest();
    String message = getDraftBoardUrlError();
    Test.stopTest();

    Assert.isTrue(message.contains('"Typo Site"'), message);
  }

  @IsTest
  static void getDraftBoardUrl_RealSiteQuery_DoesNotThrowUnhandled() {
    // No test seam: runs the real dynamic Network query, which must cope
    // with orgs where Digital Experiences isn't enabled at all.
    Test.startTest();
    try {
      String result = DraftSite.getDraftBoardUrl();
      Assert.isTrue(result.startsWith('https://'), result);
    } catch (AuraHandledException e) {
      Assert.isNotNull(e.getMessage());
    }
    Test.stopTest();
  }

  @IsTest
  static void siteUrl_StripsAuraAndLwrLoginPaths() {
    Assert.areEqual(
      'https://ghl.my.site.com/draft',
      DraftSite.siteUrl('https://ghl.my.site.com/draft/s/login'),
      'Aura site'
    );
    Assert.areEqual(
      'https://ghl.my.site.com/draft',
      DraftSite.siteUrl('https://ghl.my.site.com/draft/login'),
      'LWR site'
    );
    Assert.areEqual(
      'https://ghl.my.site.com',
      DraftSite.siteUrl('https://ghl.my.site.com/login'),
      'Site at the domain root'
    );
  }
}
