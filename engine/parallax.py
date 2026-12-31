from pathlib import Path
from PIL import Image
def cutout(image_path,out,index):
    try:
        import cv2, numpy as np
        from rembg import remove
        im=Image.open(image_path).convert("RGB"); rgba=remove(im).convert("RGBA")
        mask=cv2.medianBlur(np.array(rgba.getchannel("A")),5); binary=(mask>32).astype("uint8")*255
        if (binary>0).mean()<.025 or (binary>0).mean()>.92: return None
        binary=cv2.morphologyEx(binary,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8))
        bg=cv2.inpaint(np.array(im),binary,9,cv2.INPAINT_TELEA)
        fg=np.dstack([np.array(im),binary])
        bp=Path(out)/f"scene_{index:03d}_bg.png"; fp=Path(out)/f"scene_{index:03d}_fg.png"
        Image.fromarray(bg).save(bp); Image.fromarray(fg,"RGBA").save(fp); return bp,fp
    except Exception as e:
        print(f"Optional rembg cut-out skipped: {e}",flush=True); return None
