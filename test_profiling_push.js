const pprof = require('@datadog/pprof');
const FormData = require('form-data');
const fetch = require('node-fetch');

pprof.heap.start(524288, 32);
setTimeout(async () => {
  try {
    const profile = pprof.heap.profile();
    const encoded = await pprof.encode(profile);
    pprof.heap.stop();
    console.log('Encoded bytes:', encoded.length);

    const eventJson = {
      attachments: ['heap.pprof'],
      start: new Date(Date.now() - 30000).toISOString(),
      end: new Date(Date.now()).toISOString(),
      family: 'node',
      version: '4',
      tags_profiler: 'service:expresscart,env:devdemo,version:1.0.0,language:javascript,runtime:nodejs,runtime_arch:arm64,runtime_os:linux,runtime_version:v18.20.8,process_id:1,profiler_version:1.0.0,format:pprof',
      info: {
        application: {
          env: 'devdemo',
          service: 'expresscart',
          start_time: new Date().toISOString(),
          version: '1.0.0'
        },
        platform: {
          hostname: 'expresscart',
          kernel_name: 'Linux',
          kernel_release: '5.15.0',
          kernel_version: '#1 SMP'
        },
        profiler: {
          activation: 'injected_agent',
          ssi: { mechanism: 'injected_agent' },
          version: '1.0.0'
        },
        runtime: {
          available_processors: 4,
          engine: 'nodejs',
          libuv_threadpool_size: 4,
          version: '18.20.8'
        }
      }
    };

    const formData = new FormData();
    formData.append('heap', encoded, { filename: 'heap.pprof', contentType: 'application/octet-stream' });
    formData.append('event', JSON.stringify(eventJson), { filename: 'event.json', contentType: 'application/json' });

    const res = await fetch('http://host.docker.internal:9529/profiling/v1/input', {
      method: 'POST',
      headers: {
        ...formData.getHeaders(),
        'DD-EVP-ORIGIN': 'dd-trace-js',
        'DD-EVP-ORIGIN-VERSION': '0.1.0'
      },
      body: formData,
      timeout: 10000
    });
    console.log('HTTP:', res.status);
    console.log('Body:', await res.text());
  } catch(e) {
    console.error('Error:', e.message);
  }
  setTimeout(() => process.exit(0), 1000);
}, 500);
