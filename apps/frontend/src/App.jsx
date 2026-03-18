import { useEffect, useState } from 'react';

const API_URL = import.meta.env.VITE_API_GATEWAY_URL || '/api';
const POLL_INTERVAL_MS = 30_000;

function useApi(initialPath) {
  const [state, setState] = useState({ loading: true, error: null, data: null });

  const fetchData = async (path) => {
    setState({ loading: true, error: null, data: null });
    try {
      const response = await fetch(`${API_URL}${path}`);
      const data = await response.json();
      setState({ loading: false, error: null, data });
    } catch (error) {
      setState({ loading: false, error, data: null });
    }
  };

  useEffect(() => {
    fetchData(initialPath);
  }, [initialPath]);

  return { ...state, refresh: () => fetchData(initialPath) };
}

function App() {
  const health = useApi('/health');
  const users = useApi('/users');
  const [formState, setFormState] = useState({ email: '', name: '' });
  const [message, setMessage] = useState(null);

  const submitUser = async (event) => {
    event.preventDefault();
    setMessage(null);

    try {
      const response = await fetch(`${API_URL}/users`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ email: formState.email, full_name: formState.name }),
      });

      if (!response.ok) {
        const error = await response.json().catch(() => ({}));
        throw new Error(error.detail || 'Failed to create user');
      }

      setMessage({ type: 'success', text: 'User created successfully!' });
      setFormState({ email: '', name: '' });
      users.refresh();
    } catch (error) {
      setMessage({ type: 'error', text: error.message });
    }
  };

  useEffect(() => {
    const interval = setInterval(() => {
      health.refresh();
      users.refresh();
    }, POLL_INTERVAL_MS);
    return () => clearInterval(interval);
  }, [health, users]);

  const renderHealth = () => {
    if (health.loading) return <p>Loading...</p>;
    if (health.error) return <div className="error">Failed to connect to API Gateway</div>;

    const { status, version, timestamp } = health.data || {};

    return (
      <>
        <div className="health-status">
          <span className={`health-dot ${status !== 'healthy' ? 'unhealthy' : ''}`} />
          <span>API Gateway: {status}</span>
        </div>
        <p style={{ marginTop: '0.5rem', color: '#888', fontSize: '0.9rem' }}>
          Version: {version || 'N/A'} | Timestamp: {timestamp}
        </p>
      </>
    );
  };

  const renderUsers = () => {
    if (users.loading) return <p>Loading users...</p>;
    if (users.error)
      return <div className="error">Failed to load users: {users.error.message}</div>;

    const list = users.data || [];
    if (list.length === 0) {
      return <p style={{ color: '#888' }}>No users found. Add your first user above!</p>;
    }

    return (
      <table>
        <thead>
          <tr>
            <th>ID</th>
            <th>Email</th>
            <th>Full Name</th>
            <th>Created At</th>
          </tr>
        </thead>
        <tbody>
          {list.map((user) => (
            <tr key={user.id}>
              <td>{user.id}</td>
              <td>{user.email}</td>
              <td>{user.full_name}</td>
              <td>{new Date(user.created_at).toLocaleString()}</td>
            </tr>
          ))}
        </tbody>
      </table>
    );
  };

  return (
    <div className="container">
      <header>
        <h1>SRE Learning Lab</h1>
        <p className="subtitle">Production-Ready Microservices Platform</p>
      </header>

      <div className="grid">
        <div className="card">
          <h2>System Health</h2>
          {renderHealth()}
        </div>

        <div className="card">
          <h2>Add New User</h2>
          <form onSubmit={submitUser}>
            <div className="form-group">
              <label htmlFor="email">Email</label>
              <input
                id="email"
                value={formState.email}
                onChange={(e) => setFormState({ ...formState, email: e.target.value })}
                required
                placeholder="user@example.com"
              />
            </div>
            <div className="form-group">
              <label htmlFor="name">Full Name</label>
              <input
                id="name"
                value={formState.name}
                onChange={(e) => setFormState({ ...formState, name: e.target.value })}
                required
                placeholder="John Doe"
              />
            </div>
            <button type="submit" className="btn">
              Add User
            </button>
          </form>
          {message ? (
            <div className={message.type === 'error' ? 'error' : 'success'}>{message.text}</div>
          ) : null}
        </div>
      </div>

      <div className="card">
        <h2>Users List</h2>
        {renderUsers()}
      </div>
    </div>
  );
}

export default App;
