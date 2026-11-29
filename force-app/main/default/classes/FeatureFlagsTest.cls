@IsTest(testFor='ApexClass:FeatureFlags, ApexClass:TestDataFactory')
public class FeatureFlagsTest {
  @IsTest
  static void isAuctionDraftEnabled_NoRecords_IsOff() {
    Test.startTest();
    Boolean result = FeatureFlags.isAuctionDraftEnabled();
    Test.stopTest();

    Assert.isFalse(result, 'Flags should default to off');
  }

  @IsTest
  static void isAuctionDraftEnabled_OrgDefaultOn_IsOn() {
    TestDataFactory.setAuctionDraftEnabled(UserInfo.getOrganizationId(), true);

    Test.startTest();
    Boolean result = FeatureFlags.isAuctionDraftEnabled();
    Test.stopTest();

    Assert.isTrue(result, 'Org Default should enable the flag for everyone');
  }

  @IsTest
  static void isAuctionDraftEnabled_PilotUserOn_OrgDefaultOff_IsOn() {
    TestDataFactory.setAuctionDraftEnabled(UserInfo.getOrganizationId(), false);
    TestDataFactory.setAuctionDraftEnabled(UserInfo.getUserId(), true);

    Test.startTest();
    Boolean result = FeatureFlags.isAuctionDraftEnabled();
    Test.stopTest();

    Assert.isTrue(result, 'A user-level record should win over Org Default');
  }

  @IsTest
  static void isAuctionDraftEnabled_OtherUserPiloting_IsOff() {
    User otherUser = new User(
      Alias = 'pilot',
      Email = 'pilot@ghl.test',
      EmailEncodingKey = 'UTF-8',
      LastName = 'Pilot',
      LanguageLocaleKey = 'en_US',
      LocaleSidKey = 'en_GB',
      ProfileId = UserInfo.getProfileId(),
      TimeZoneSidKey = 'Europe/London',
      Username = 'pilot.' + System.currentTimeMillis() + '@ghl.test'
    );
    // runAs keeps the User insert from tripping MIXED_DML_OPERATION with
    // the custom setting insert below.
    System.runAs(new User(Id = UserInfo.getUserId())) {
      insert otherUser;
    }
    TestDataFactory.setAuctionDraftEnabled(otherUser.Id, true);

    Test.startTest();
    Boolean result = FeatureFlags.isAuctionDraftEnabled();
    Test.stopTest();

    Assert.isFalse(
      result,
      'Piloting with one user should not enable the flag for anyone else'
    );
  }

  @IsTest
  static void isAuctionDraftEnabled_ProfileOn_IsOn() {
    TestDataFactory.setAuctionDraftEnabled(UserInfo.getProfileId(), true);

    Test.startTest();
    Boolean result = FeatureFlags.isAuctionDraftEnabled();
    Test.stopTest();

    Assert.isTrue(result, 'A profile-level record should enable the flag');
  }
}
