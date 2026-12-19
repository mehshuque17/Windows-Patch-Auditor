// Exercise the embedded script against a minimal DOM in Node.
const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync(__dirname+'/SampleReport.html','utf8');
function element(){return {children:[],value:'',append(x){this.children.push(x)},replaceChildren(){this.children=[]},classList:{toggle(){return true}}}}
const dom={},get=k=>dom[k]??=element();
get('#payload').textContent=html.split('id="payload">')[1].split('</script>')[0];
get('select').value='All servers';
vm.runInNewContext(html.split('<script>')[1].split('</script>')[0],{document:{querySelector:get,createElement:element,body:element()}});
function count(n){assert.equal(get('tbody').children.length,n)}
count(8);get('input').value='WEB';get('input').oninput();count(2);
get('select').value='Pending reboot';get('select').onchange();count(1);
get('input').value='';get('select').value='Error';get('select').onchange();count(1);
get('#theme').onclick();assert.equal(get('#theme').textContent,'Light mode');
console.log('Dashboard logic passed');
