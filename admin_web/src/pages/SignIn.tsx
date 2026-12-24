import { useState, type FormEvent } from 'react';
import { api, useAdminState } from '../data/api';
import { Icon } from '../components/ui';
import { setLang, t, useLang } from '../i18n';

/** Sign-in for the live admin. Only accounts with role admin on the server get in. */
export function SignIn() {
  const s = useAdminState();
  const lang = useLang();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const busy = s.auth === 'checking';
  const submit = (e: FormEvent) => {
    e.preventDefault();
    if (email.trim() && password) void api.signIn?.(email, password);
  };
  return (
    <div className="signin">
      <form className="card signin-card" onSubmit={submit}>
        <div className="row" style={{ justifyContent: 'space-between' }}>
          <span className="brand">JordanSide <span>{t('Admin')}</span></span>
          <button type="button" className="btn btn-ghost btn-sm" onClick={() => setLang(lang === 'ar' ? 'en' : 'ar')} lang={lang === 'ar' ? 'en' : 'ar'}>
            <Icon name="globe" size={16} /> {lang === 'ar' ? 'English' : 'العربية'}
          </button>
        </div>
        <h1>{t('Sign in')}</h1>
        <p className="muted small">{t('Use an account that has the admin role on the JordanSide server.')}</p>
        {s.auth === 'not_admin' ? (
          <>
            <p className="alert alert-warn">{t('{email} is signed in but is not an admin. Ask the project owner to give this account the admin role.', { email: s.currentAdmin.name })}</p>
            <button type="button" className="btn btn-secondary" onClick={() => void api.signOut?.()}>{t('Sign out')}</button>
          </>
        ) : (
          <>
            <label className="stack small">{t('Email')}
              <input type="email" autoComplete="username" required value={email} onChange={(e) => setEmail(e.target.value)} disabled={busy} />
            </label>
            <label className="stack small">{t('Password')}
              <input type="password" autoComplete="current-password" required value={password} onChange={(e) => setPassword(e.target.value)} disabled={busy} />
            </label>
            {s.authError && <p className="alert alert-bad small" role="alert">{s.authError}</p>}
            <button className="btn btn-primary" type="submit" disabled={busy || !email.trim() || !password}>{busy ? t('Checking…') : t('Sign in')}</button>
          </>
        )}
      </form>
    </div>
  );
}
