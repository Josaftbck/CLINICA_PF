export function FormField({ error, id, label, ...props }) {
  return (
    <div className="form-field">
      <label className="form-label fw-semibold" htmlFor={id}>
        {label}
      </label>
      <input
        id={id}
        className={`form-control form-control-lg ${error ? 'is-invalid' : ''}`}
        aria-invalid={Boolean(error)}
        aria-describedby={error ? `${id}-error` : undefined}
        {...props}
      />
      {error ? (
        <span className="invalid-feedback d-block" id={`${id}-error`}>
          {error}
        </span>
      ) : null}
    </div>
  );
}
