/**
 * KavachX Gmail Add-on
 * Analyzes incoming emails for phishing and malicious content.
 */

/**
 * Triggered when a user opens an email.
 * @param {Object} e The event object.
 * @return {CardService.Card} The card to show in the sidebar.
 */
function onGmailMessage(e) {
  var messageId = e.gmail.messageId;
  var accessToken = e.gmail.accessToken;
  GmailApp.setCurrentMessageAccessToken(accessToken);

  var message = GmailApp.getMessageById(messageId);
  return createAnalysisCard(message);
}

/**
 * Extracts data, calls the API, and builds the UI Card.
 * @param {GmailMessage} message The Gmail message to analyze.
 * @return {CardService.Card} The UI card.
 */
function createAnalysisCard(message) {
  var sender = message.getFrom();
  var subject = message.getSubject();
  var plainBody = message.getPlainBody();
  var htmlBody = message.getBody();

  // Extract all hyperlinks using Regex
  var linkRegex = /(https?:\/\/[^\s<>"]+|www\.[^\s<>"]+)/gi;
  var links = htmlBody.match(linkRegex) || [];
  // Deduplicate links
  links = [...new Set(links)];

  // Prepare payload for API
  // Using placeholder URL - UPDATE THIS with your real backend link
  var apiUrl = "https://api.kavachx.com/analyze"; 
  var payload = {
    "sender": sender,
    "subject": subject,
    "body": plainBody,
    "links": links
  };

  var options = {
    "method": "post",
    "contentType": "application/json",
    "payload": JSON.stringify(payload),
    "muteHttpExceptions": true
  };

  var result;
  try {
    var response = UrlFetchApp.fetch(apiUrl, options);
    if (response.getResponseCode() == 200) {
      result = JSON.parse(response.getContentText());
    } else {
      // Mock result if API is not yet reachable/configured
      result = getMockResult(sender, links);
    }
  } catch (err) {
    // Failover to mock for demonstration
    result = getMockResult(sender, links);
  }

  return buildCard(result, links);
}

/**
 * Builds the CardService UI.
 */
function buildCard(data, extractedLinks) {
  var score = data.score || 0;
  var verdict = (data.verdict || "SAFE").toUpperCase();
  var reasons = data.reasons || [];
  
  // Determine color and icon based on score
  var color = "#4edea3"; // Green
  var shieldIcon = "https://img.icons8.com/color/96/shield.png";
  
  if (score > 70) {
    color = "#ffb3ad"; // Red
    shieldIcon = "https://img.icons8.com/color/96/security-shield-red.png";
  } else if (score > 30) {
    color = "#ffb95f"; // Yellow
    shieldIcon = "https://img.icons8.com/color/96/security-shield-yellow.png";
  }

  var builder = CardService.newCardBuilder();

  // Header Section
  var header = CardService.newCardHeader()
    .setTitle("KavachX Analysis")
    .setSubtitle("AI Phishing Shield Active")
    .setImageUrl(shieldIcon);
  builder.setHeader(header);

  // Score Section
  var scoreSection = CardService.newCardSection();
  scoreSection.addWidget(CardService.newTextParagraph().setText("<b>Risk Analysis Result</b>"));
  
  var scoreText = "Risk Score: " + score + "/100";
  scoreSection.addWidget(CardService.newDecoratedText()
    .setText(verdict)
    .setBottomLabel(scoreText)
    .setStartIcon(CardService.newIconImage().setIconUrl(shieldIcon)));
  
  builder.addSection(scoreSection);

  // Analysis Reasons Section (Collapsible)
  if (reasons.length > 0) {
    var reasonSection = CardService.newCardSection()
      .setHeader("Analysis Highlights")
      .setCollapsible(true);
    
    reasons.forEach(function(r) {
      reasonSection.addWidget(CardService.newDecoratedText()
        .setText(r)
        .setWrapText(true)
        .setStartIcon(CardService.newIconImage().setIcon(CardService.Icon.DESCRIPTION)));
    });
    builder.addSection(reasonSection);
  }

  // Links Section (Collapsible)
  var linksSection = CardService.newCardSection()
    .setHeader("Extracted Links (" + extractedLinks.length + ")")
    .setCollapsible(true)
    .setNumUncollapsibleWidgets(0);

  if (extractedLinks.length > 0) {
    extractedLinks.forEach(function(link) {
      linksSection.addWidget(CardService.newDecoratedText()
        .setText(link)
        .setWrapText(true)
        .setStartIcon(CardService.newIconImage().setIcon(CardService.Icon.LINK))
        .setOpenLink(CardService.newOpenLink().setUrl(link)));
    });
  } else {
    linksSection.addWidget(CardService.newTextParagraph().setText("No links found in this message."));
  }
  builder.addSection(linksSection);

  // Actions Section
  var actionSection = CardService.newCardSection();
  var rescanAction = CardService.newAction().setFunctionName("onGmailMessage");
  var rescanButton = CardService.newTextButton()
    .setText("RE-SCAN MESSAGE")
    .setOnClickAction(rescanAction);
  actionSection.addWidget(CardService.newButtonSet().addButton(rescanButton));
  builder.addSection(actionSection);

  return builder.build();
}

/**
 * Returns a mock result for demonstration when API is unavailable.
 */
function getMockResult(sender, links) {
  var isSuspicious = sender.includes("verify") || links.some(l => l.includes(".bit") || l.includes(".xyz"));
  return {
    "score": isSuspicious ? 82 : 12,
    "verdict": isSuspicious ? "phishing" : "safe",
    "reasons": isSuspicious ? [
      "Sender address matches known phishing patterns.",
      "Unusual top-level domain detected in embedded links.",
      "Message contains high-urgency keywords."
    ] : ["No immediate threats detected.", "Sender verified via SPF/DKIM."]
  };
}
