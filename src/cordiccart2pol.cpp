// Float sweep source, reconstructed on 2026-12-27 from the code pasted in chat on 2026-12-22.
// Only ITERATIONS and the 1/G constant changed between float runs.
#include "cordiccart2pol.h"
data_t Kvalues[NO_ITER] = {1,	0.500000000000000,	0.250000000000000,	0.125000000000000,	0.0625000000000000,	0.0312500000000000,	0.0156250000000000,	0.00781250000000000,	0.00390625000000000,	0.00195312500000000,	0.000976562500000000,	0.000488281250000000,	0.000244140625000000,	0.000122070312500000,	6.10351562500000e-05,	3.05175781250000e-05};
data_t angles[NO_ITER] = {0.785398163397448,	0.463647609000806,	0.244978663126864,	0.124354994546761,	0.0624188099959574,	0.0312398334302683,	0.0156237286204768,	0.00781234106010111,	0.00390623013196697,	0.00195312251647882,	0.000976562189559320,	0.000488281211194898,	0.000244140620149362,	0.000122070311893670,	6.10351561742088e-05,	3.05175781155261e-05};
const data_t PI = 3.14159265f;

#define ITERATIONS 12   // swept: 8, 10, 11, 12, 16 (1/G = 0.607259f for 8, 0.607253f otherwise)
void cordiccart2pol(data_t x, data_t y, data_t * r,  data_t * theta)
{
	data_t offset = 0;
	if (x < 0) {
		if (y > 0) offset = PI;
		else offset = -PI;
		x = -x;
		y = -y;
	}
	data_t working_theta = 0;
	for (int i = 0; i < ITERATIONS; i++) {
		data_t x_old = x;
		if (y >= 0) {
			x = x + y * Kvalues[i];
			y = y - x_old * Kvalues[i];
			working_theta += angles[i];
		} else {
			x = x - y * Kvalues[i];
			y = y + x_old * Kvalues[i];
			working_theta -= angles[i];
		}
	}
	*r = x * 0.607253f;
	*theta = working_theta + offset;
}
