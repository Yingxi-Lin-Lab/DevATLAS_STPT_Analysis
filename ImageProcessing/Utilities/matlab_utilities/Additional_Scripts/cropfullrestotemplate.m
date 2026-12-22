myimg=niftiread("S402_RawCh0_fullres.nii");
myimginfo=niftiinfo("S402_RawCh0_fullres.nii");
padimg=myimg(182:end,1:160,126:end);%for398,401/2(:,1:153,:);%for396/7/9,400
myimginfo.ImageSize=[7071,160,4904,1];
myimginfo.raw.dim(2:4)=[7071,160,4904];
niftiwrite(padimg,"S402_RawCh0_fullres_crop.nii",myimginfo);