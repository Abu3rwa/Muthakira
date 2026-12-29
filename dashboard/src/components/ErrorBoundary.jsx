import { Component } from 'react';
import i18n from '../i18n/index.js';
import Icon from './Icon.jsx';

export default class ErrorBoundary extends Component {
  constructor(props) {
    super(props);
    this.state = { failed: false };
  }

  static getDerivedStateFromError() {
    return { failed: true };
  }

  componentDidCatch(error) {
    // The console is the only place an operator can read the stack; the screen
    // stays free of internals.
    console.error('Dashboard render failed', error);
  }

  render() {
    const { failed } = this.state;
    if (!failed) return this.props.children;
    return (
      <div className="page">
        <div className="card">
          <div className="card__body stack">
            <Icon name="alert" />
            <h1>{i18n.t('app.crashTitle')}</h1>
            <p className="muted">{i18n.t('app.crashBody')}</p>
            <div className="row">
              <button
                type="button"
                className="btn btn--primary"
                onClick={() => this.setState({ failed: false })}
              >
                {i18n.t('app.retry')}
              </button>
              <button type="button" className="btn btn--outline" onClick={() => window.location.reload()}>
                {i18n.t('app.crashReload')}
              </button>
            </div>
          </div>
        </div>
      </div>
    );
  }
}
