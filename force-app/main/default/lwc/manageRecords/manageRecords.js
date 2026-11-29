import { LightningElement, wire } from "lwc";
import { NavigationMixin } from "lightning/navigation";
import { showToast } from "c/toastUtility";
import syncNFLTeams from "@salesforce/apex/MFLManageByeWeeks.manageByeWeeks";
import syncNFLPlayers from "@salesforce/apex/MFLManagePlayers.managePlayers";
import syncMFLFranchises from "@salesforce/apex/MFLManageOwners.manageOwners";
import resetDraft from "@salesforce/apex/LeagueSetup.resetDraft";
import getDraftBoardUrl from "@salesforce/apex/DraftSite.getDraftBoardUrl";

export default class ManageRecords extends NavigationMixin(LightningElement) {
  isProcessing;
  draftBoardUrl;
  draftBoardUrlError;

  // Wired rather than fetched on click: navigating after an await can get
  // the new tab caught by the browser's popup blocker.
  @wire(getDraftBoardUrl)
  wiredDraftBoardUrl({ data, error }) {
    this.draftBoardUrl = data;
    this.draftBoardUrlError = error?.body?.message;
  }

  openBoard() {
    this.navigateToDraftSite("");
  }

  openControls() {
    //TODO: This doesn't work as it doesn't log the user in properly
    this.navigateToDraftSite("/s/commissioner");
  }

  navigateToDraftSite(path) {
    if (this.draftBoardUrl) {
      this.navigateToPage(this.draftBoardUrl + path);
    } else {
      showToast(
        "Can't open the draft board",
        this.draftBoardUrlError || "The draft site is still loading.",
        "error"
      );
    }
  }

  handleReset() {
    this.isProcessing = true;
    resetDraft()
      .then(() => {
        showToast("Reset Successful", null, "success");
      })
      .catch((error) => {
        showToast("Reset unsuccessful", error.body.message, "error");
      })
      .finally(() => {
        this.isProcessing = false;
      });
  }

  navigateToPage(url) {
    this[NavigationMixin.Navigate](
      {
        type: "standard__webPage",
        attributes: {
          url: url,
        },
      },
      false
    );
  }

  syncTeams() {
    this.isProcessing = true;
    syncNFLTeams()
      .then(() => {
        showToast("Sync successful", null, "success");
      })
      .catch((error) => {
        showToast("Sync unsuccessful", error.body.message, "error");
      })
      .finally(() => {
        this.isProcessing = false;
      });
  }
  syncPlayers() {
    this.isProcessing = true;
    syncNFLPlayers()
      .then(() => {
        showToast("Sync successful", null, "success");
      })
      .catch((error) => {
        showToast("Sync unsuccessful", error.body.message, "error");
      })
      .finally(() => {
        this.isProcessing = false;
      });
  }
  syncFranchises() {
    this.isProcessing = true;
    syncMFLFranchises()
      .then(() => {
        showToast("Sync successful", null, "success");
      })
      .catch((error) => {
        showToast("Sync unsuccessful", error.body.message, "error");
      })
      .finally(() => {
        this.isProcessing = false;
      });
  }
}
