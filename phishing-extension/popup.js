// popup.js

document.addEventListener('DOMContentLoaded', async () => {
  const loggedIn = document.getElementById('logged-in');
  const loggedOut = document.getElementById('logged-out');
  const signInBtn = document.getElementById('sign-in-btn');
  const signOutBtn = document.getElementById('sign-out-btn');
  const rescanBtn = document.getElementById('rescan-btn');
  const userEmail = document.getElementById('user-email');

  // Check if already signed in via locally cached token
  chrome.storage.local.get(['pg_access_token'], (result) => {
    const token = result.pg_access_token;
    if (token) {
      showLoggedIn(token);
    } else {
      loggedOut.style.display = 'block';
      loggedIn.style.display = 'none';
    }
  });

  signInBtn.addEventListener('click', () => {
    chrome.runtime.sendMessage({ type: 'GET_AUTH_TOKEN', interactive: true }, (response) => {
      if (response?.error) {
        console.error('Auth error:', response.error);
        return;
      }
      if (response?.token) {
        showLoggedIn(response.token);
      }
    });
  });

  signOutBtn.addEventListener('click', () => {
    chrome.runtime.sendMessage({ type: 'SIGN_OUT' }, () => {
      loggedIn.style.display = 'none';
      loggedOut.style.display = 'block';
    });
  });

  rescanBtn.addEventListener('click', () => {
    chrome.tabs.query({ active: true, currentWindow: true }, (tabs) => {
      if (tabs[0]?.url?.includes('mail.google.com')) {
        chrome.tabs.reload(tabs[0].id);
        window.close();
      }
    });
  });

  async function showLoggedIn(token) {
    loggedOut.style.display = 'none';
    loggedIn.style.display = 'block';

    // Fetch user info
    try {
      const res = await fetch('https://www.googleapis.com/oauth2/v2/userinfo', {
        headers: { Authorization: `Bearer ${token}` }
      });
      const user = await res.json();
      userEmail.textContent = user.email || 'Unknown';
    } catch (e) {
      userEmail.textContent = 'Signed in';
    }

    // Load stats from storage
    chrome.storage.local.get(['pg_stats'], (result) => {
      const stats = result.pg_stats || { phishing: 0, suspicious: 0, safe: 0 };
      document.getElementById('stat-phishing').textContent = stats.phishing;
      document.getElementById('stat-suspicious').textContent = stats.suspicious;
      document.getElementById('stat-safe').textContent = stats.safe;
    });
  }
});
