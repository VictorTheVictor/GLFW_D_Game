import std.math;

float toRadians(float degrees) nothrow
{
	return degrees * (PI / 180.0);
}

float[4][4] mat4id()
{
	return
	[
		[1.0f, 0.0f, 0.0f, 0.0f],
		[0.0f, 1.0f, 0.0f, 0.0f],
		[0.0f, 0.0f, 1.0f, 0.0f],
		[0.0f, 0.0f, 0.0f, 1.0f]
	];
}

struct mat4
{
	float[4][4] data = mat4id;

	float[4][4] crossMultiply(mat4 B)
	{
		float[4][4] result = 0;
		foreach(i; 0..4)
			foreach(j; 0 .. 4)
				foreach(k; 0 .. 4)
					result[i][j] += data[i][k] * B.data[k][j];
		return result;
	}

	void scale(float x, float y, float z)
	{
		mat4 scaleMatrix;

		scaleMatrix.data[0][0] *= x;
		scaleMatrix.data[1][1] *= y;
		scaleMatrix.data[2][2] *= z;

		data = crossMultiply(scaleMatrix);
	}

	void scale(float scale)
	{
		mat4 scaleMatrix;

		scaleMatrix.data[0][0] *= scale;
		scaleMatrix.data[1][1] *= scale;
		scaleMatrix.data[2][2] *= scale;

		data = crossMultiply(scaleMatrix);
	}

	void translate(float x, float y, float z)
	{
		mat4 translationMatrix;

		translationMatrix.data[3][0] += x;
		translationMatrix.data[3][1] += y;
		translationMatrix.data[3][2] += z;

		data = crossMultiply(translationMatrix);
	}

	void shearX(float a, float b)
	{
		mat4 shearMatrix;

		shearMatrix.data[1][0] += a;
		shearMatrix.data[2][0] += b;

		data = crossMultiply(shearMatrix);
	}

	void shearY(float a, float b)
	{
		mat4 shearMatrix;

		shearMatrix.data[0][1] += a;
		shearMatrix.data[2][1] += b;

		data = crossMultiply(shearMatrix);
	}

	void shearZ(float a, float b)
	{
		mat4 shearMatrix;

		shearMatrix.data[1][2] += a;
		shearMatrix.data[0][2] += b;

		data = crossMultiply(shearMatrix);
	}

	void rotate(float yaw, float pitch, float roll)
	{
		rotateX(yaw);
		rotateY(pitch);
		rotateZ(roll);
	}

	void rotate(float degrees)
	{
		rotateX(degrees);
		rotateY(degrees);
		rotateZ(degrees);
	}

	void rotateX(float degrees)
	{
		float degreesRadian = toRadians(degrees);
		mat4 rotationMatrix;

		rotationMatrix.data[1][1] = cos(degreesRadian);
		rotationMatrix.data[1][2] = -sin(degreesRadian);
		rotationMatrix.data[2][1] = sin(degreesRadian);
		rotationMatrix.data[2][2] = cos(degreesRadian);

		data = crossMultiply(rotationMatrix);
	}

	void rotateY(float degrees)
	{
		float degreesRadian = toRadians(degrees);
		mat4 rotationMatrix;

		rotationMatrix.data[0][0] = cos(degreesRadian);
		rotationMatrix.data[0][2] = sin(degreesRadian);
		rotationMatrix.data[2][0] = -sin(degreesRadian);
		rotationMatrix.data[2][2] = cos(degreesRadian);

		data = crossMultiply(rotationMatrix);
	}

	void rotateZ(float degrees)
	{
		float degreesRadian = toRadians(degrees);
		mat4 rotationMatrix;

		rotationMatrix.data[0][0] = cos(degreesRadian);
		rotationMatrix.data[0][1] = -sin(degreesRadian);
		rotationMatrix.data[1][0] = sin(degreesRadian);
		rotationMatrix.data[1][1] = cos(degreesRadian);

		data = crossMultiply(rotationMatrix);
	}
}

mat4 getProjectionMatrix(float fov, float aspectRatio, float near, float far)
{
	mat4 projectionMatrix;
	fov = toRadians(fov);

	projectionMatrix.data[0][0] = 1/(aspectRatio-tan(fov/2));
	projectionMatrix.data[1][1] = 1/tan(fov/2);
	projectionMatrix.data[2][2] = -(far+near)/(far-near);
	projectionMatrix.data[2][3] = -1;
	projectionMatrix.data[3][2] = -2*far*near/(far-near);
	projectionMatrix.data[3][3] = 0;

	return projectionMatrix;
}

mat4 getViewMatrix(vec3 cameraPosition, vec3 targetPosition, vec3 up)
{
	vec3 forward = (targetPosition - cameraPosition).normalize();
	vec3 right = (forward ~ up).normalize();
	up = right ~ forward;
	mat4 viewMatrix;
	foreach(i; 0 .. 3)
	{
		viewMatrix.data[i][0] = right.data[i];
		viewMatrix.data[i][1] = up.data[i];
		viewMatrix.data[i][2] = -forward.data[i];
	}
	viewMatrix.data[3][0] = -(right*cameraPosition);
	viewMatrix.data[3][1] = -(up*cameraPosition);
	viewMatrix.data[3][2] = forward*cameraPosition;
	return viewMatrix;
}

struct vec4
{
	float[4] data = [0.0f, 0.0f, 0.0f, 0.0f];

	this(float x, float y, float z)
	{
		data[0] = x;
		data[1] = y;
		data[2] = z;
	}

	this(float x, float y, float z, float w)
	{
		data[0] = x;
		data[1] = y;
		data[2] = z;
		data[3] = w;
	}

	void addVector(vec4 addVector)
	{
		foreach(i; 0 .. 4) data[i] += addVector.data[i];
	}

	void subtractVector(vec4 subtractionVector)
	{
		foreach(i; 0 .. 4) data[i] -= subtractionVector.data[i];
	}

	void scalarMultiply(float scalar)
	{
		foreach(i; 0 .. 4) data[i] *= scalar;
	}

	void scalarDivide(float scalar)
	{
		foreach(i; 0 .. 4) data[i] /= scalar;
	}

	vec4 getCrossMatrix(mat4 matrix)
	{
		return crossMatrix(this, matrix);
	}

	float dotVector(vec4 dotVector)
	{
		float result = 0;
		foreach(i; 0 .. 4) result += data[i]*dotVector.data[i];
		return result;
	}
}

vec4 crossMatrix(vec4 vector, mat4 matrix)
{
	vec4 result;
	foreach(i; 0 .. 4)
		foreach(j; 0 .. 4)
			result.data[i] += matrix.data[i][j] * vector.data[j];
	return result;
}

struct vec3
{
	float[3] data = [0.0f, 0.0f, 0.0f];

	this(float _x, float _y, float _z) nothrow
	{
		data[0] = _x;
		data[1] = _y;
		data[2] = _z;
	}

	this(float _x) nothrow
	{
		data[0] = _x;
		data[1] = _x;
		data[2] = _x;
	}

	@property float length() nothrow
	{
		return sqrt
		(
			data[0] * data[0] +
			data[1] * data[1] +
			data[2] * data[2]
		);
	}

	@property float x()
	{
        return data[0];
    }

    @property void x(float value)
    {
        data[0] = value;
    }

    @property float y() {
        return data[1];
    }

    @property void y(float value)
    {
        data[1] = value;
    }

    @property float z() {
        return data[2];
    }

    @property void z(float value)
    {
        data[2] = value;
    }

	vec3 normalize() nothrow
	{
		if(length == 0) return vec3();
		return vec3(data[0] / length(), data[1] / length(), data[2] / length());
	}

	@property vec3 normal()
	{
		if(length == 0) return vec3();
		return vec3(data[0] / length(), data[1] / length(), data[2] / length());
	}

	void addVector(vec3 addVector)
	{
		foreach(i; 0 .. 3) data[i] = addVector.data[i] + data[i];
	}

	vec3 opBinary(string op : "~")(vec3 B)
	{
		vec3 result;
		foreach(i; 0 .. 3) result.data[i] = this.data[(i+1)%3]*B.data[(i+2)%3]-this.data[(i+2)%3]*B.data[(i+1)%3];
		return result;
	}void opOpAssign(string op : "~")(vec3 B)
	{
		this = this ~ B;
	}

	float opBinary(string op : "*")(vec3 B)
	{
		float result = 0;
		foreach(i; 0 .. 3) result += data[i]*B.data[i];
		return result;
	}

	vec3 opBinary(string op : "*")(float B)
	{
		vec3 result;
		foreach(i; 0 .. 3) result.data[i] = data[i] * B;
		return result;
	}void opOpAssign(string op : "*")(float B)
	{
		this = this * B;
	}

	vec3 opBinary(string op : "+")(vec3 B)
	{
		vec3 result;
		foreach(i; 0 .. 3) result.data[i] = data[i] + B.data[i];
		return result;
	}void opOpAssign(string op : "+")(vec3 B)
	{
		this = this + B;
	}

	vec3 opBinary(string op : "-")(vec3 B)
	{
		vec3 result;
		foreach(i; 0 .. 3) result.data[i] = data[i] - B.data[i];
		return result;
	}void opOpAssign(string op : "-")(vec3 B)
	{
		this = this - B;
	}
}

struct vec2
{
	float[2] data = [0.0f, 0.0f];

	@property float x()
	{
        return data[0];
    }

    @property void x(float value)
    {
        data[0] = value;
    }

    @property float y() {
        return data[1];
    }

    @property void y(float value)
    {
        data[1] = value;
    }
}
