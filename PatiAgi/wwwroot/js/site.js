document.addEventListener('DOMContentLoaded', () => {
    const toggle = document.getElementById('navToggle');
    const nav = document.getElementById('mainNav');
    if (toggle && nav) toggle.addEventListener('click', () => nav.classList.toggle('open'));

    const secici = document.querySelector('[data-foto]');
    if (secici) secici.addEventListener('change', () => fotografiHazirla(secici));
});

async function fotografiHazirla(secici) {
    const onizleme = document.querySelector('[data-foto-onizleme]');
    const gonder = secici.form.querySelector('[type=submit]');
    const dosya = secici.files[0];
    onizleme.hidden = true;
    if (!dosya) return;

    gonder.disabled = true;
    try {
        const resim = await createImageBitmap(dosya);
        const oran = Math.min(1, 1600 / Math.max(resim.width, resim.height));
        const tuval = document.createElement('canvas');
        tuval.width = Math.round(resim.width * oran);
        tuval.height = Math.round(resim.height * oran);
        const cizim = tuval.getContext('2d');
        cizim.fillStyle = '#fff';
        cizim.fillRect(0, 0, tuval.width, tuval.height);
        cizim.drawImage(resim, 0, 0, tuval.width, tuval.height);

        const kucuk = await new Promise(bitti => tuval.toBlob(bitti, 'image/jpeg', 0.85));
        const liste = new DataTransfer();
        liste.items.add(new File([kucuk], 'fotograf.jpg', { type: 'image/jpeg' }));
        secici.files = liste.files;
        onizleme.src = URL.createObjectURL(kucuk);
        onizleme.hidden = false;
    } catch {
    } finally {
        gonder.disabled = false;
    }
}
