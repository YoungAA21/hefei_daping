let token = '';

// Remove credentials retained by earlier versions.
if (typeof window !== 'undefined') {
    for (const key of ['token', 'access_token', 'user_info']) {
        try {
            window.localStorage.removeItem(key);
            window.sessionStorage.removeItem(key);
        } catch {
            // In-memory authentication also works when browser storage is blocked.
        }
    }
}

export const getToken = () => token;
export function setToken(value) { token = value || ''; }
export function clearAuth() { token = ''; }
