document.getElementById('year').textContent = new Date().getFullYear();
(function(){
  const form=document.getElementById('terminal-form');
  const input=document.getElementById('terminal-command');
  const output=document.getElementById('terminal-output');
  if(!form||!input||!output)return;
  const commands={
    help:['Comandos disponibles:','whoami · skills · projects · contact · clear · help'],
    whoami:['Jorge Pérez Mateo','Técnico informático · Soporte IT · Sistemas y redes','Valencia, España'],
    skills:['Windows · Linux · PowerShell','Networking · Soporte L1/L2 · Microsoft 365','Diagnóstico · Automatización · Documentación técnica'],
    projects:['Automatización Windows — script de diagnóstico','Laboratorio de sistemas y redes — casos reproducibles','Escribe contact para conectar o visita la sección Proyectos.'],
    contact:['LinkedIn: linkedin.com/in/jorge-perez-mateo-90a333305/','Correo: jorgeperezmateo1@gmail.com']
  };
  function line(value,cls){
    const p=document.createElement('p');
    if(cls)p.className=cls;
    p.textContent=value;
    output.appendChild(p);
  }
  form.addEventListener('submit',function(event){
    event.preventDefault();
    const cmd=input.value.trim().toLowerCase();
    input.value='';
    if(!cmd)return;
    if(cmd==='clear'){output.replaceChildren();return;}
    line('PS C:\\Jorge> '+cmd,'terminal-prompt');
    (commands[cmd]||['Comando no disponible. Escribe help.']).forEach(item=>line(item));
    output.scrollTop=output.scrollHeight;
  });
})();
