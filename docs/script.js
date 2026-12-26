document.getElementById('year').textContent = new Date().getFullYear();
(function(){
  const form=document.getElementById('terminal-form');
  const input=document.getElementById('terminal-command');
  const output=document.getElementById('terminal-output');
  if(!form||!input||!output)return;
  const commands={
    help:['Comandos disponibles:','whoami · skills · projects · contact · clear · help'],
    whoami:['Jorge Pérez Mateo','Técnico informático · Soporte IT · Sistemas y redes','Valencia, España'],
    skills:['Windows · Linux · PowerShell · Docker','Networking · Soporte L1/L2 · Microsoft 365','Ansible · Terraform · Prometheus · Grafana · Kubernetes (laboratorio)'],
    projects:["Observabilidad HTTP y Windows — 94,18 % → 77,42 % de ocupación · 155,17 GiB recuperados","Gestión de configuración Linux — 2 nodos · HTTP 200 · segunda ejecución changed=0","Infraestructura como código local — 2 → 3 nodos · plan final sin cambios","Windows IT Automation Toolkit — 4 secciones observadas en Windows 11 Pro","Sistemas y diagnóstico de redes — DNS, ICMP y TCP verificados en equipo propio","Identidades: Active Directory y Azure RBAC — AD DS validado; Azure sin desplegar","Infraestructura empresarial Windows — 3 VMs en Hyper-V; control de accesos, GPO y recuperación verificados", "Kubernetes: despliegue y recuperación — Validación local y CI; 3/3 réplicas disponibles tras rollback","Auditoría de seguridad Linux — Pruebas con fixtures sintéticos","Copias y recuperación verificada — Validación local y CI: 2/2 hashes idénticos y corrupción detectada", "JPM IT Lab: Intune y Entra ID — MDM, bloqueo de 300 s, PowerToys y recuperación de comunicación", "Azure SysAdmin con Terraform — despliegue comunicado; UFW y reconciliación IaC pendiente", "Consulta la sección Proyectos para ver código y evidencias."],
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
    (Object.hasOwn(commands,cmd)?commands[cmd]:['Comando no disponible. Escribe help.']).forEach(item=>line(item));
    output.scrollTop=output.scrollHeight;
  });
})();
