/* The estimator RHO of OpenCV 3.4.20, see image_cv_rho.c. */
#ifndef MOC_IMAGE_CV_RHO_H
#define MOC_IMAGE_CV_RHO_H
#define MOC_CV_RHO_ROOM(n) ((size_t)(n) * (sizeof(unsigned) + 2))
int moc_cv_rho(const float *src, const float *dst, int n, double threshold, int max_iters, double confidence, void *room, double H[9], unsigned char *mask, int (*stop)(void));
#endif
