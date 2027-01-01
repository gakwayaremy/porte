// Calls on(name) once for each thing that has happened, as record.sh reports it.
let seen = 0
setInterval(() => {
  const s = document.createElement('script')
  s.src = 'state.js?' + Date.now()
  s.onload = () => { while (seen < STATE.length) on(STATE[seen++]); s.remove() }
  document.body.appendChild(s)
}, 150)
