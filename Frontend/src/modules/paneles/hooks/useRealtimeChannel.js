import { useEffect, useMemo, useState } from 'react';

function getWsBaseUrl() {
  const apiBase = import.meta.env.VITE_API_BASE_URL || '/api';
  if (apiBase.startsWith('http')) {
    return apiBase.replace(/^http/, 'ws');
  }
  if (window.location.hostname === '127.0.0.1' || window.location.hostname === 'localhost') {
    return 'ws://127.0.0.1:8000/api';
  }
  const protocol = window.location.protocol === 'https:' ? 'wss:' : 'ws:';
  return `${protocol}//${window.location.host}${apiBase}`;
}

export function useRealtimeChannel(path, onMessage) {
  const [status, setStatus] = useState('desconectado');
  const [lastEvent, setLastEvent] = useState(null);

  const wsUrl = useMemo(() => `${getWsBaseUrl()}${path}`, [path]);

  useEffect(() => {
    if (!path) return undefined;

    let socket;
    let reconnectTimer;
    let closedByEffect = false;

    function connect() {
      setStatus('conectando');
      socket = new WebSocket(wsUrl);

      socket.onopen = () => setStatus('conectado');
      socket.onclose = () => {
        setStatus('reconectando');
        if (!closedByEffect) {
          reconnectTimer = window.setTimeout(connect, 2500);
        }
      };
      socket.onerror = () => setStatus('error');
      socket.onmessage = (event) => {
        try {
          const message = JSON.parse(event.data);
          setLastEvent(message);
          onMessage?.(message);
        } catch {
          setLastEvent({ type: 'actualizacion_recibida' });
        }
      };
    }

    connect();

    return () => {
      closedByEffect = true;
      window.clearTimeout(reconnectTimer);
      socket?.close();
    };
  }, [onMessage, path, wsUrl]);

  return { status, lastEvent };
}
